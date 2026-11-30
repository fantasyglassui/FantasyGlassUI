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
    local h = ns.bubbleHistory
    local okT, stamp = pcall(date, "%H:%M")
    h[#h + 1] = { name = name, text = text, kind = kind, time = okT and stamp or "" }
    while #h > HISTORY do table.remove(h, 1) end
end
function ns:ShowHeard()
    local h = ns.bubbleHistory
    if #h == 0 then ns:Print("Nothing said nearby yet.") return end
    ns:Print("Said nearby (newest last):")
    for _, e in ipairs(h) do
        local yell = (e.kind == "YELL" or e.kind == "MONSTER_YELL") and ("|cffff6060" .. ns:Tr("yells") .. "|r ") or ""
        ns:PrintRaw(format("|cff9a9a9a%s|r %s%s: %s", e.time, yell, e.name, e.text))
    end
end
ns:NewModule("chatBubbles", function()
    local CB = C_ChatBubbles
    if not (type(CB) == "table" and CB.GetAllChatBubbles) then return end

    -- who said what, so a bubble can be given its speaker's name
    local recent = {}
    local said, saidN = {}, 0                               -- (14.0) when each speaker last said each line
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID",
                         "CHAT_MSG_RAID_LEADER", "CHAT_MSG_MONSTER_SAY", "CHAT_MSG_MONSTER_YELL", "CHAT_MSG_MONSTER_PARTY" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    -- (14.0, bubble idea 13) the languages you speak, so a line in one you don't (the other faction's) is named
    local known
    local function Knows(lang)
        if not known then
            known = {}
            local okN, n = pcall(GetNumLanguages)
            for i = 1, (okN and tonumber(n)) or 0 do
                local okL, name = pcall(GetLanguageByIndex, i)
                if okL and type(name) == "string" then known[name] = true end
            end
        end
        return known[lang] == true
    end
    ns.BubbleKnowsLanguage = Knows
    -- (14.0, bubble idea 14) players whose bubbles you muted (/fgui bubblemute Name); their chat lines stay
    function ns.BubbleMuted(name)
        if type(name) ~= "string" or name == "" then return false end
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
        saidN = saidN + 1
        if saidN > 200 then
            for k, at in pairs(said) do if now - at > 60 then said[k] = nil end end
            saidN = 0
        end
        local friend                                          -- (14.0, bubble idea 3) a friend or a guildmate
        if type(guid) == "string" and not ns:IsSecret(guid) then
            local okF, f = pcall(function() return C_FriendList and C_FriendList.IsFriend and C_FriendList.IsFriend(guid) end)
            local okG, g = pcall(function() return IsGuildMember and IsGuildMember(guid) end)
            friend = (okF and ns.Yes(f)) and "friend" or (okG and ns.Yes(g)) and "guild" or nil
        end
        local foreign = type(lang) == "string" and lang ~= "" and not ns:IsSecret(lang) and not (kind and kind:find("^MONSTER")) and not Knows(lang) and lang or nil
        recent[text] = { name = (sender:gsub("%-.*$", "")), class = class, at = now, kind = kind, again = again, friend = friend, foreign = foreign }
        ns.BubbleHeardLine(sender:gsub("%-.*$", ""), text, kind)
    end))
    -- Bubbles only appear when someone speaks, so the look below runs for a while after a line is
    -- heard and sleeps the rest of the time. (Any chat line wakes it, even one the add-on can't read.)
    local awakeUntil = 0
    local wake = CreateFrame("Frame")
    for _, e in ipairs({ "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID",
                         "CHAT_MSG_RAID_LEADER", "CHAT_MSG_MONSTER_SAY", "CHAT_MSG_MONSTER_YELL", "CHAT_MSG_MONSTER_PARTY" }) do
        pcall(wake.RegisterEvent, wake, e)
    end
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
        if type(me) ~= "string" or me == "" or ns:IsSecret(me) then return text, false end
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

    -- (13.5.23) The channel's own color (the game's chat colors), for every kind but a plain say,
    -- which keeps the theme's colors; an NPC's say is the theme's too, with its name in gold.
    local function KindColor(kind)
        if type(kind) ~= "string" or kind == "SAY" or kind == "MONSTER_SAY" then return nil end
        local info = type(ChatTypeInfo) == "table" and ChatTypeInfo[kind]
        if kind == "MONSTER_YELL" then info = info or (ChatTypeInfo and ChatTypeInfo.YELL) end
        if kind == "MONSTER_PARTY" then info = info or (ChatTypeInfo and ChatTypeInfo.PARTY) end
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
    local function Dress(holder, str)
        holder.suiBubble = true
        local chan = {}                                      -- (13.5.23) the parts that take the channel's color
        local function Chan(t, role, a) chan[#chan + 1] = { t = t, role = role, a = a }; return t end
        local glass = (ns.style == "GLASS")
        local round = ns:CanRound()
        local alpha = glass and 0.92 or 0.97
        local function tex(part, sub, layer)
            local t = holder:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
            t.sui, t.part = true, part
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
        fill:SetPoint("TOPLEFT", str, "TOPLEFT", glass and -15 or -13, 9)
        fill:SetPoint("BOTTOMRIGHT", str, "BOTTOMRIGHT", glass and 12 or 13, -9)
        if round then ns:SliceTexture(fill, "round.tga") else fill:SetTexture(ns.FLAT) end
        ns:Paint(fill, "SetVertexColor", "window", alpha)
        local lt = ns.theme.light

        if glass then
            local shadow = tex("shadow", -8)                 -- the same shape in shadow, a little lower and wider
            shadow:SetPoint("TOPLEFT", fill, "TOPLEFT", -2, 0)
            shadow:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 2, -4)
            if round then ns:SliceTexture(shadow, "round.tga") else shadow:SetTexture(ns.FLAT) end
            shadow:SetVertexColor(0, 0, 0, 0.34)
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
        elseif ns.style == "CELESTIAL" then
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
            local g = tex("gem", 5, "BORDER")
            g:SetTexture(ns.MEDIA .. "starcut\\diamond.tga")
            g:SetSize(9, 9)
            g:SetPoint("CENTER", fill, point, 0, 0)
            ns:Paint(g, "SetVertexColor", "@accent", 1)
            Chan(g, "@accent", 1)
            gems[#gems + 1] = g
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
        local tailEdge = tex("tailEdge", -1)
        tailEdge:SetTexture(ns.MEDIA .. "tail_edge.tga")
        tailEdge:SetAllPoints(tail)
        ns:Paint(tailEdge, "SetVertexColor", "@border", 1)
        Chan(tailEdge, "@border", 1)
        if not glass and ns.style ~= "CELESTIAL" then             -- (13.5.23) Fantasy: a seal where the tail joins
            local seal = tex("seal", 6, "BORDER")
            seal:SetTexture(ns.MEDIA .. "dot.tga")
            seal:SetSize(9, 9)
            seal:SetPoint("CENTER", fill, "BOTTOM", 0, drop - 1)
            ns:Paint(seal, "SetVertexColor", "@accent", 1)
            Chan(seal, "@accent", 1)
        end

        -- The speaker's name, on a tab of its own: a floating chip on glass, attached on fantasy.
        local name = holder:CreateFontString(nil, "OVERLAY")
        ns:Font(name, 11, true)
        name:SetPoint("BOTTOMLEFT", fill, "TOPLEFT", (glass and 13 or 11) + 15, glass and 7 or 4)
        local mark = holder:CreateTexture(nil, "OVERLAY")       -- (13.5.23) the speaker's class
        mark.sui, mark.part = true, "mark"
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

        -- (13.5.23) a new bubble pops in; a yell gives a small shake
        if holder.CreateAnimationGroup then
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
        end
    end

    local function Style(bubble)
        if type(bubble) ~= "table" or (bubble.IsForbidden and bubble:IsForbidden()) then return end
        local holder = bubble.GetChildren and bubble:GetChildren()        -- newer clients keep the art on a child frame
        if type(holder) ~= "table" or not holder.GetRegions then holder = bubble end
        if holder.IsForbidden and holder:IsForbidden() then return end
        local str = holder.suiString or FindString(holder)
        if not str then return end

        if not holder.suiBubble then Dress(holder, str) end
        ns:StripArt(holder)                                 -- Blizzard's bubble and tail (ours are tagged and kept)
        local size = tonumber(ns.db.bubbleFont) or 13
        local okT, said = pcall(str.GetText, str)
        local boss = okT and type(said) == "string" and not ns:IsSecret(said) and recent[said] and recent[said].kind == "MONSTER_YELL"
        boss = boss and ns.db.bubbleBossBig ~= false or false
        local family = okT and type(said) == "string" and not ns:IsSecret(said) and NeedsFamily(said) or false
        if holder.suiFontSize ~= size or holder.suiFontScale ~= ns.fontScale or holder.suiBoss ~= boss or holder.suiFamilyOn ~= family then    -- (only when it changed: this runs ten times a second)
            holder.suiFontSize, holder.suiFontScale, holder.suiBoss, holder.suiFamilyOn = size, ns.fontScale, boss, family
            if family then
                ns:Font(str, size)
                ns:LanguageFont(str, "koKR")                    -- (any code with its own face: the family is used, every alphabet in it)
            else
                if rawget(str, "suiFamily") or rawget(str, "suiFixedFont") then ns:LanguageFont(str, nil) end
                if boss then ns:Font(str, size + 3, true) else ns:Font(str, size) end   -- (14.0) a boss's yell: bigger, in the heading face
            end
        end

        -- (13.5.23) what is said: a new line pops in (a yell shakes); letters the fonts can't draw go
        local ok, text = pcall(str.GetText, str)
        local who
        if ok and type(text) == "string" and not ns:IsSecret(text) then
            who = recent[text]
            if text ~= holder.suiText then                   -- (a new line, or the game reused the bubble)
                local clean = Drawable(text)
                local quiet = who and who.again and ns.db.bubbleQuietRepeats ~= false
                if quiet then clean = Quiet(clean ~= "" and clean or text) end
                holder.suiQuiet = quiet
                if ns.db.bubbleMarkers ~= false then clean = Markers(clean ~= "" and clean or text) end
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
                if holder.suiCall and holder.suiShake and ns.db.bubbleMotion ~= false then pcall(holder.suiShake.Play, holder.suiShake) end
                if clean ~= text and clean ~= "" then
                    if who then recent[clean] = who end
                    pcall(str.SetText, str, clean)
                    text = clean
                end
                holder.suiMine = mine
                holder.suiText = text
                holder.suiGen = nil                               -- (the game may have colored the words again)
                if ns.db.bubbleMotion ~= false then
                    if holder.suiPop then pcall(holder.suiPop.Play, holder.suiPop) end
                    local k = who and who.kind
                    if holder.suiShake and (k == "YELL" or k == "MONSTER_YELL") then pcall(holder.suiShake.Play, holder.suiShake) end
                end
            end
            if who and GetTime() - who.at >= 20 then who = nil end
        end

        -- (14.0, bubble idea 16) in a fight, all but boss yells and your group's lines step back
        local k = who and who.kind
        local keep = k == "MONSTER_YELL" or k == "PARTY" or k == "PARTY_LEADER" or k == "RAID" or k == "RAID_LEADER" or k == "MONSTER_PARTY"
        local fight = ns.db.bubbleCombatQuiet ~= false and not keep and ns.Yes(UnitAffectingCombat and UnitAffectingCombat("player"))
        local muted = who and ns.BubbleMuted(who.name) or false
        local want = (muted and 0) or (fight and 0.4) or (holder.suiQuiet and 0.6) or 1
        -- (14.0, bubble idea 5) your own bubbles: an accent bar along the right side
        local me = UnitName and UnitName("player")
        local own = ns.db.bubbleOwnBar ~= false and who and type(me) == "string" and not ns:IsSecret(me) and who.name == me or false
        if holder.suiOwnBar and holder.suiOwnShown ~= own then holder.suiOwnShown = own; holder.suiOwnBar:SetShown(own) end
        if holder.suiAlphaWant ~= want then holder.suiAlphaWant = want; pcall(holder.SetAlpha, holder, want) end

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
        if holder.suiKind ~= kind or holder.suiGen ~= themeGen or holder.suiStarcut ~= ns.StarcutOn() or holder.suiMineShown ~= mineLook then
            holder.suiKind, holder.suiGen, holder.suiStarcut, holder.suiMineShown = kind, themeGen, ns.StarcutOn(), mineLook
            local tr, tg, tb = RoleRGB("text")
            pcall(str.SetTextColor, str, tr, tg, tb)
            local cr, cg, cb = KindColor(kind)
            for _, c in ipairs(holder.suiChan or {}) do
                local r, g, b = cr, cg, cb
                if not r then r, g, b = RoleRGB(c.role) end
                pcall(c.t.SetVertexColor, c.t, r, g, b, c.a)
            end
            local halo = holder.suiHalo
            if halo then
                if holder.suiMine then                         -- (14.0) your name: the glow in your accent, pulsing (red when a boss says it)
                    local a = holder.suiBossNamed and { 1, 0.15, 0.1 } or ns.theme.accent
                    halo:SetVertexColor(a[1], a[2], a[3], holder.suiBossNamed and 0.9 or 0.7); halo:Show()
                    if holder.suiNamePulse and ns.db.bubbleMotion ~= false then pcall(holder.suiNamePulse.Play, holder.suiNamePulse) end
                elseif mineLook == "call" or mineLook == "keyword" then   -- (14.0) a battleground call, or one of your keywords
                    if mineLook == "call" then halo:SetVertexColor(1, 0.35, 0.1, 0.85) else halo:SetVertexColor(0.4, 1, 0.6, 0.6) end
                    halo:Show()
                    if holder.suiNamePulse and ns.db.bubbleMotion ~= false then pcall(holder.suiNamePulse.Play, holder.suiNamePulse) end
                else
                    if holder.suiNamePulse then pcall(holder.suiNamePulse.Stop, holder.suiNamePulse) end
                    if cr then halo:SetVertexColor(cr, cg, cb, 0.35); halo:Show() else halo:Hide() end
                end
            end
            local cut = ns.StarcutOn()
            for _, g in ipairs(holder.suiGems or {}) do g:SetShown(cut) end
            if holder.suiGlint then holder.suiGlint:SetShown(cut) end
        end

        -- speaker's name, when we saw the line that this bubble is showing
        local label = holder.suiName
        local shown = false
        if ns.db.bubbleNames and who then
            local star = (who.friend and ns.db.bubbleFriends ~= false) and ("|T" .. ns.MEDIA .. "sparkle.tga:12:12|t ") or ""
            local tongue = (who.foreign and ns.db.bubbleLanguage ~= false) and ("  |cff9a9a9a" .. format(ns:Tr("speaks %s"), who.foreign) .. "|r") or ""
            label:SetText(star .. who.name .. tongue)                -- (14.0) a star for a friend or guildmate; "speaks Orcish" for the other faction
            local npc = type(who.kind) == "string" and who.kind:find("^MONSTER") ~= nil
            local r, g, b = ns:ClassRGB(who.class)
            if npc then ns:Unpaint(label, "SetTextColor"); label:SetTextColor(1, 0.82, 0.25)
            elseif r then ns:Unpaint(label, "SetTextColor"); label:SetTextColor(r, g, b)
            else ns:Paint(label, "SetTextColor", "dim") end
            local mark = holder.suiMark
            local tc = (not npc) and who.class and type(CLASS_ICON_TCOORDS) == "table" and CLASS_ICON_TCOORDS[who.class]
            if mark then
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
        end
    end
    ns.StyleBubble = Style
    -- (for tests) note a line as heard from someone; with no name, forget it
    function ns:BubbleHeard(text, name, class, kind)
        recent[text] = name and { name = name, class = class, at = GetTime(), kind = kind } or nil
    end

    local function Poll()
        if GetTime() > awakeUntil then return end
        local ok, list = pcall(CB.GetAllChatBubbles, false)          -- false: skip the ones the game has locked
        if not ok or type(list) ~= "table" then return end
        for _, bubble in pairs(list) do pcall(Style, bubble) end
    end
    ns.BubblePoll = Poll
    ns:Every(0.1, "Chat bubbles", Poll)

    -- forget old lines so the table never grows
    ns:Every(30, "Chat bubbles", function()
        local now = GetTime()
        for text, who in pairs(recent) do
            if now - who.at > 30 then recent[text] = nil end
        end
    end)
end)
