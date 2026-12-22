local _, ns = ...

-- (14.0, bubble ideas 8, 21, 28, 30, 36, 69) Lines the game makes no bubble for, as speech notes (SpeechNotes.lua),
-- and the chat bubbles' sound cues. Each has its own switch, off at first; all of them read each time (no reload).
--
--   bubbleGroupNotes   your group's /e emotes, party lines from too far away for a bubble (or with the game's party
--                      bubbles off), and guild lines from guildmates near you: a note over their nameplate when it
--                      shows, else in the notes stack. (Guild chat from the whole guild would bury the stack.)
--   bubbleWhisperPeek  a whisper as a short, dimmed note over the sender's nameplate when it shows; never in
--                      Streamer mode (whispers are private).
--   bubbleMyEmotes     your own emotes as a small note over your character, seen only by you.
--   bubbleChimes       with the sound pack on: a soft chime for a party line, a raid warning and your name, each at
--                      most once in a while. (Add-ons cannot tell whether the game is in the background, so the
--                      chimes play either way; the game's own "Sound in background" setting decides if you hear them.)
--   bubbleRoleplay     roleplay mode, read by ChatBubbles.lua: emotes as narration, OOC in (( )) dimmed, no realm,
--                      class or guild after a name. The helpers are here.
--   bubbleVendorQuiet  merchants you have opened: their lines in a muted bubble (ChatBubbles.lua). Known honestly:
--                      the merchant window names the one you trade with.
--
-- Nothing is sent, nobody is asked anything, and the notes go away in Quiet mode, as all notes do.
local type, ipairs, tonumber, pcall = type, ipairs, tonumber, pcall

local function DB() return type(ns.db) == "table" and ns.db or {} end
local function Plain(v) return type(v) == "string" and not ns:IsSecret(v) and v ~= "" end
local Short = ns.SpeechShortName
local NameOf = ns.ReadUnitName
local function Now()
    local ok, t = pcall(GetTime)
    return (ok and type(t) == "number" and not ns:IsSecret(t)) and t or 0
end
local function KindRGB(kind)
    local info = type(ChatTypeInfo) == "table" and ChatTypeInfo[kind]
    if type(info) == "table" and type(info.r) == "number" then return { info.r, info.g, info.b } end
    return nil
end

------------------------------------------------------------------------------------------
-- (21) Roleplay mode
------------------------------------------------------------------------------------------
function ns.BubbleRoleplayOn() return DB().bubbleRoleplay == true end
-- A line with its out-of-character parts, ((like this)), dimmed. Returns the line and true when all of it is OOC.
function ns.BubbleRoleplayText(text)
    if type(text) ~= "string" or ns:IsSecret(text) or not text:find("((", 1, true) then return text, false end
    local out = text:gsub("%(%(.-%)%)", function(ooc) return "|cff8a8a8a" .. ooc .. "|r" end)
    local rest = text:gsub("%(%(.-%)%)", ""):gsub("%s+", "")
    return out, rest == "" and out ~= text
end

------------------------------------------------------------------------------------------
-- (69) Merchants you have opened: their names, kept (two hundred at most, the newest)
------------------------------------------------------------------------------------------
function ns.BubbleRememberVendor(name)
    if not Plain(name) then return false end
    local db = DB()
    if type(db.bubbleVendorNames) ~= "table" then db.bubbleVendorNames = {} end
    local list = db.bubbleVendorNames
    for i = #list, 1, -1 do if list[i] == name then table.remove(list, i) end end
    list[#list + 1] = name
    while #list > 200 do table.remove(list, 1) end
    return true
end
function ns.BubbleIsVendor(name)
    if DB().bubbleVendorQuiet == false or not Plain(name) or type(DB().bubbleVendorNames) ~= "table" then return false end
    for _, v in ipairs(DB().bubbleVendorNames) do if v == name then return true end end
    return false
end

------------------------------------------------------------------------------------------
-- When the new notes stay away: the bubbles hidden (command, Quiet mode, a hide switch, a quiet place), the
-- speaker muted or ignored, or a fight while bubbles step back or hide there (bubbleFight).
------------------------------------------------------------------------------------------
local function Fighting()
    local ok, v = pcall(UnitAffectingCombat, "player")
    return ok and ns.Yes(v)
end
function ns.BubbleNoteHeld(sender, guid)
    if ns.quietOn then return true end
    if ns.BubbleHideReason and ns.BubbleHideReason() then return true end
    if ns.BubbleMuted and ns.BubbleMuted(sender) then return true end
    if ns.BubbleIgnored and DB().bubbleIgnored ~= false and ns.BubbleIgnored(guid, sender) then return true end
    local db = DB()
    if (db.bubbleHideCombat or db.bubbleCombatQuiet ~= false) and Fighting() then return true end
    return false
end
local function Words(text, limit)                            -- (the bubbles' own cleaning: drawable letters, links folded)
    if ns.BubbleDrawable then text = ns.BubbleDrawable(text) end
    if ns.BubbleMarkers and DB().bubbleMarkers ~= false then text = ns.BubbleMarkers(text) end
    if limit and ns.BubbleFoldCut then
        local head = ns.BubbleFoldCut(text, limit)
        if head then text = head .. " \226\128\166" end
    elseif ns.BubbleFold then
        text = ns.BubbleFold(text)
    end
    if ns.BubbleRoleplayOn() then text = ns.BubbleRoleplayText(text) end
    return text
end

------------------------------------------------------------------------------------------
-- (8 and 36) What a chat line is worth as a note. `ctx`: { me, group (the speaker is in your group), guildmate,
-- near (the speaker is in view), partyBubbles (the game's party bubbles are on) }. Returns a note or nil.
------------------------------------------------------------------------------------------
local EMOTES = { EMOTE = true, TEXT_EMOTE = true }
function ns.BubbleGroupNote(kind, sender, text, ctx)
    if not Plain(kind) or not Plain(sender) or not Plain(text) or type(ctx) ~= "table" then return nil end
    local db, name = DB(), Short(sender)
    local mine = ctx.me ~= nil and name == ctx.me
    if EMOTES[kind] then
        local line = kind == "EMOTE" and (name .. " " .. text) or text    -- (a /e comes without the name; a /wave has it)
        if mine then
            if db.bubbleMyEmotes ~= true then return nil end
            return { kind = "emote", switch = "bubbleMyEmotes", name = name, text = Words(line), noTab = true,
                     rgb = KindRGB("EMOTE"), over = name, overMe = true }
        end
        if db.bubbleGroupNotes ~= true or not ctx.group then return nil end
        return { kind = "emote", switch = "bubbleGroupNotes", name = name, text = Words(line), noTab = true, rgb = KindRGB("EMOTE"), over = name }
    end
    if mine or db.bubbleGroupNotes ~= true then return nil end
    if kind == "PARTY" or kind == "PARTY_LEADER" then
        if ctx.near and ctx.partyBubbles then return nil end            -- (the game shows that one as a bubble)
        return { kind = "party", switch = "bubbleGroupNotes", name = name, text = Words(text), rgb = KindRGB("PARTY"), over = name }
    elseif kind == "GUILD" then
        if not (ctx.near and ctx.guildmate) then return nil end
        return { kind = "guild", switch = "bubbleGroupNotes", name = name, text = Words(text), rgb = KindRGB("GUILD"), over = name }
    end
    return nil
end
-- (30 and 61) A whisper as a short, dimmed note over the sender. Never in Streamer mode.
function ns.BubbleWhisperNote(sender, text)
    if DB().bubbleWhisperPeek ~= true or not ns.Streaming or ns.Streaming() then return nil end
    if not Plain(sender) or not Plain(text) then return nil end
    local name = Short(sender)
    return { kind = "whisper", switch = "bubbleWhisperPeek", name = name, text = Words(text, 80), rgb = KindRGB("WHISPER"),
             over = name, dim = true }
end

------------------------------------------------------------------------------------------
-- (28) Sound cues through the sound pack: which one a line calls for, or nil. One a line, your name first; each
-- kind at most once in its gap. In a fight while bubbles step back or hide there, only a raid warning and your name.
------------------------------------------------------------------------------------------
local CHIME_GAP = { name = 10, warn = 4, party = 8 }
local chimeAt = {}
local NAME_KINDS = { SAY = true, YELL = true, PARTY = true, PARTY_LEADER = true, RAID = true, RAID_LEADER = true,
                     INSTANCE_CHAT = true, INSTANCE_CHAT_LEADER = true, GUILD = true, OFFICER = true }
local function SaysName(text, me)
    if not Plain(me) then return false end
    local lower, lme, pos = text:lower(), me:lower(), 1
    while true do
        local s1, e1 = lower:find(lme, pos, true)
        if not s1 then return false end
        local before, after = s1 > 1 and lower:sub(s1 - 1, s1 - 1) or "", lower:sub(e1 + 1, e1 + 1)
        if not before:find("[%w\128-\255]") and not after:find("[%w\128-\255]") then return true end
        pos = e1 + 1
    end
end
function ns.BubbleChimeForget() chimeAt = {} end
function ns.BubbleChimeFor(kind, text, sender, me, now, fight)
    local db = DB()
    if db.bubbleChimes ~= true or not db.soundPack or ns.quietOn then return nil end
    if not Plain(kind) or not Plain(text) then return nil end
    if Plain(sender) and Plain(me) and Short(sender) == me then return nil end
    now = tonumber(now) or Now()
    local want
    if NAME_KINDS[kind] and SaysName(text, me) then want = "name"
    elseif kind == "RAID_WARNING" then want = "warn"
    elseif (kind == "PARTY" or kind == "PARTY_LEADER") and not (fight and (db.bubbleHideCombat or db.bubbleCombatQuiet ~= false)) then want = "party" end
    if not want then return nil end
    local last = chimeAt[want]
    if last and now >= last and now - last < CHIME_GAP[want] then return nil end
    chimeAt[want] = now
    return want
end

------------------------------------------------------------------------------------------
-- (119) A bubble's line read aloud (ChatBubbles.lua calls this for each new line), with the add-on's own voice
-- (Alerts.lua ns:Speak) and only while spoken alerts or reading aloud are on. The words alone in Streamer mode.
-- Your own lines are not read. (16.0.2) Only lines that are for you: your group, your target or focus, a
-- whisper, or a boss in a dungeon or raid; never a stranger or a town's chatter, and at most one every 4 seconds.
------------------------------------------------------------------------------------------
local spokeAt
local function UnitNamed(unit)
    if type(UnitName) ~= "function" then return nil end
    local ok, n = pcall(UnitName, unit)
    return ok and Plain(n) and n or nil
end
function ns.BubbleSpeakFor(name, kind)                       -- (16.0.2) is this line for you?
    if not Plain(kind) then return false end
    if kind:find("WHISPER", 1, true) then return true end
    if kind == "MONSTER_YELL" or kind == "RAID_BOSS_EMOTE" then
        local ok, inside, where = pcall(IsInInstance or function() return false end)
        return ok and ns.Yes(inside) and (where == "party" or where == "raid") or false
    end
    if not Plain(name) then return false end
    if name == UnitNamed("target") or name == UnitNamed("focus") then return true end
    if kind:find("^MONSTER") then return false end           -- (an NPC you have not targeted: town chatter)
    return ns.SpeechRosterContains and ns.SpeechRosterContains(name) or false
end
function ns.BubbleSpeakText(name, text, kind, me)
    local db = DB()
    if db.bubbleSpeak ~= true or not (db.speakAlerts or db.readDialog) or ns.quietOn then return nil end
    if not Plain(text) or not Plain(kind) then return nil end
    if kind:find("WHISPER", 1, true) and (not ns.Streaming or ns.Streaming()) then return nil end
    if Plain(name) and Plain(me) and name == me then return nil end
    if not ns.BubbleSpeakFor(name, kind) then return nil end
    local words = ns.BubblePlainText and ns.BubblePlainText(text) or text
    words = words:gsub("%(%(.-%)%)", ""):gsub("%s+", " ")
    if words:find("^%s*$") then return nil end
    if EMOTES[kind] or kind == "MONSTER_EMOTE" or not Plain(name) or (ns.Streaming and ns.Streaming()) then return words end
    return name .. ": " .. words
end
function ns.BubbleSpeakLine(name, text, kind)
    local said = ns.BubbleSpeakText(name, text, kind, NameOf("player"))
    if not said or not ns.Speak then return false end
    local now = Now()
    if spokeAt and now >= spokeAt and now - spokeAt < 4 then return false end
    if ns:Speak(said, kind:find("WHISPER", 1, true) and "whisper" or nil) then spokeAt = now; return true end
    return false
end

------------------------------------------------------------------------------------------
-- What sets them off
------------------------------------------------------------------------------------------
local function InGroup(name)
    return ns.SpeechRosterContains and ns.SpeechRosterContains(name) or false
end
local function Near(name)                                    -- in view: a unit the game names near you, or a nameplate
    local unit = ns.BubbleUnitFor and ns.BubbleUnitFor(name)
    if not unit then return false end
    if type(UnitIsVisible) ~= "function" then return true end
    local ok, v = pcall(UnitIsVisible, unit)
    return ok and ns.Yes(v)
end
local function PartyBubbles()
    if type(GetCVarBool) ~= "function" then return true end
    local ok, v = pcall(GetCVarBool, "chatBubblesParty")
    return ok and ns.Yes(v)
end
local NOTE_EVENTS = { CHAT_MSG_EMOTE = true, CHAT_MSG_TEXT_EMOTE = true, CHAT_MSG_PARTY = true, CHAT_MSG_PARTY_LEADER = true,
                      CHAT_MSG_GUILD = true, CHAT_MSG_WHISPER = true }
local ev = CreateFrame("Frame")
for _, e in ipairs({ "CHAT_MSG_EMOTE", "CHAT_MSG_TEXT_EMOTE", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_GUILD",
                     "CHAT_MSG_WHISPER", "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER",
                     "CHAT_MSG_RAID_WARNING", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER", "CHAT_MSG_OFFICER",
                     "MERCHANT_SHOW" }) do
    pcall(ev.RegisterEvent, ev, e)
end
local function HandleEvent(_, event, text, sender, _, _, _, _, _, _, _, _, _, guid)
    local db = DB()
    if event == "MERCHANT_SHOW" then                         -- (69) the merchant you trade with now
        if db.bubbleVendorQuiet ~= false then ns.BubbleRememberVendor(NameOf("npc")) end
        return
    end
    if not Plain(text) or not Plain(sender) or db.chatBubbles == false then return end
    if not (db.bubbleGroupNotes or db.bubbleWhisperPeek or db.bubbleMyEmotes or db.bubbleChimes) then return end
    local kind = event:gsub("^CHAT_MSG_", "")
    local me = NameOf("player")
    local name = Short(sender)
    if db.bubbleChimes and not (ns.BubbleMuted and ns.BubbleMuted(sender)) then          -- (28)
        local chime = ns.BubbleChimeFor(kind, text, sender, me, Now(), Fighting())
        if chime and ns.PlayPackSound then ns.PlayPackSound(chime) end
    end
    if not NOTE_EVENTS[event] or not ns.SpeechNotePush then return end
    if ns.BubbleNoteHeld(sender, guid) then return end
    local note
    if kind == "WHISPER" then
        note = ns.BubbleWhisperNote(sender, text)
    else
        local mine = name == me
        if not mine and not db.bubbleGroupNotes then return end
        if mine and not db.bubbleMyEmotes then return end
        local guildmate = false
        if kind == "GUILD" and Plain(guid) and type(IsGuildMember) == "function" then
            local ok, g = pcall(IsGuildMember, guid)
            guildmate = ok and ns.Yes(g)
        elseif kind == "GUILD" then
            guildmate = true                                 -- (guild chat comes from the guild)
        end
        local emote = EMOTES[kind] == true
        local party = kind == "PARTY" or kind == "PARTY_LEADER"
        local ctx = { me = me, group = emote and not mine and InGroup(name), guildmate = guildmate, partyBubbles = party and PartyBubbles() }
        if kind ~= "EMOTE" and kind ~= "TEXT_EMOTE" and not mine then ctx.near = Near(name) end
        note = ns.BubbleGroupNote(kind, sender, text, ctx)
    end
    if note then ns.SpeechNotePush(note) end
end
ev:SetScript("OnEvent", ns:Guard("Bubble notes", function(...)
    local started = ns.VisualProfileBegin and ns.VisualProfileBegin()
    HandleEvent(...)
    if started and ns.VisualProfileEnd then ns.VisualProfileEnd("Bubble notes", started) end
end))
