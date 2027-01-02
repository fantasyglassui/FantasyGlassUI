local _, ns = ...

------------------------------------------------------------------------------------------
-- (16.0, batch D) Chat:
--   * chatTabCounts16   each chat tab: a thin divider in your accent, and how many lines came in while it
--                       was not the one you were reading (the count goes when you open it)
--   * whisperDetails16  the whisper window's tabs: the speaker in their class color and how long ago they last
--                       wrote ("5m")
--   * chatStamps16      timestamps as the game has them, off, short (12:04) or full (12:04:31), in a faint color
-- Lines are only counted, never read or changed.
------------------------------------------------------------------------------------------

-- Unread counts and dividers on the chat tabs ---------------------------------------------------
function ns.ChatUnreadText16(n)
    n = tonumber(n) or 0
    if n <= 0 then return nil end
    if n > 99 then return "99+" end
    return tostring(math.floor(n))
end
ns.chatUnread16 = {}
ns:NewModule("chatTabCounts16", function()
    local max = (Constants and Constants.ChatFrameConstants and Constants.ChatFrameConstants.MaxChatWindows) or 10
    local tabs = {}
    -- (17.0) the divider's inset from the tab's top and bottom: 16.x's, or 17.0's grid while following (Chat.lua)
    local function Space(name, v) return ns.ChatSpace16 and ns.ChatSpace16(name) or v end
    local function PlaceDivider(rec)
        rec.divider:ClearAllPoints()
        rec.divider:SetPoint("TOPRIGHT", rec.tab, "TOPRIGHT", 0, -Space("tabTop", 6))
        rec.divider:SetPoint("BOTTOMRIGHT", rec.tab, "BOTTOMRIGHT", 0, Space("tabBottom", 4))
    end
    if ns.OnSpacing17 then ns.OnSpacing17("chat: tab dividers", function() for _, rec in ipairs(tabs) do PlaceDivider(rec) end end) end
    local function Badge(rec)
        local text = ns.ChatUnreadText16(ns.chatUnread16[rec.frame])
        rec.badge:SetText(text or "")
        rec.badge:SetShown(text ~= nil)
    end
    local function Seen(frame)
        if frame.IsVisible then
            local ok, v = pcall(frame.IsVisible, frame)
            return ok and ns.Yes(v)
        end
        return false
    end
    for i = 1, max do
        local frame, tab = _G["ChatFrame" .. i], _G["ChatFrame" .. i .. "Tab"]
        if type(frame) == "table" and type(tab) == "table" and tab.CreateFontString and i ~= 2 then     -- (2: the combat log)
            local rec = { frame = frame, tab = tab }
            rec.badge = tab:CreateFontString(nil, "OVERLAY")
            ns:Font(rec.badge, 9, true)
            rawset(rec.badge, "suiHalo", true)
            rec.badge:SetPoint("TOPRIGHT", tab, "TOPRIGHT", -2, -1)
            ns:Paint(rec.badge, "SetTextColor", "@accent")
            rec.badge:Hide()
            rec.divider = tab:CreateTexture(nil, "OVERLAY")
            rec.divider:SetTexture(ns.FLAT)
            rec.divider:SetWidth(1)
            PlaceDivider(rec)
            ns:Paint(rec.divider, "SetVertexColor", "@accent", 0.45)
            tabs[#tabs + 1] = rec
            -- (the line itself is never looked at: only that one arrived)
            ns:SecureHook("Chat tab counts", frame, "AddMessage", function(self)
                if Seen(self) then return end
                ns.chatUnread16[self] = (ns.chatUnread16[self] or 0) + 1
                pcall(Badge, rec)
            end)
        end
    end
    ns.chatTabs16 = tabs
    ns:Every(0.5, "Chat tab counts", function()
        for _, rec in ipairs(tabs) do
            if (ns.chatUnread16[rec.frame] or 0) > 0 and Seen(rec.frame) then
                ns.chatUnread16[rec.frame] = 0
                pcall(Badge, rec)
            end
        end
    end)
end, { "chat" })

-- The whisper window's tabs -----------------------------------------------------------------------
function ns.WhisperNote16(c, guid)
    if type(c) ~= "table" or type(guid) ~= "string" or ns:IsSecret(guid) or guid == "" then return end
    if type(GetPlayerInfoByGUID) ~= "function" then return end
    local ok, _, class = pcall(GetPlayerInfoByGUID, guid)
    if ok and type(class) == "string" and not ns:IsSecret(class) and class ~= "" then c.class = class end
end
-- "5m", "2h", "3d": how long ago, short.
function ns.AgoShort16(seconds)
    seconds = tonumber(seconds)
    if not seconds or seconds ~= seconds or seconds < 0 then return nil end
    if seconds < 60 then return ns:Tr("now") end
    if seconds < 3600 then return format(ns:Tr("%dm"), math.floor(seconds / 60)) end
    if seconds < 86400 then return format(ns:Tr("%dh"), math.floor(seconds / 3600)) end
    return format(ns:Tr("%dd"), math.floor(seconds / 86400))
end
function ns.WhisperTabText16(c, label, now)
    if type(ns.db) ~= "table" or ns.db.whisperDetails16 ~= true or type(c) ~= "table" then return label end
    local out = label
    if type(c.class) == "string" and ns.ClassRGB then
        local r, g, b = ns:ClassRGB(c.class)
        if type(r) == "number" then out = format("|cff%02x%02x%02x%s|r", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5), out) end
    end
    local last = c.lines and c.lines[#c.lines]
    local ago = last and type(last.at) == "number" and type(now) == "number" and ns.AgoShort16(now - last.at)
    if ago then out = out .. " |cff8a909a" .. ago .. "|r" end
    return out
end

-- Timestamps ------------------------------------------------------------------------------------
ns.CHAT_STAMPS16 = { off = "none", short = "|cff8a909a%H:%M|r ", full = "|cff8a909a%H:%M:%S|r " }
function ns.ChatStampValue16(mode)
    return ns.CHAT_STAMPS16[mode]
end
function ns:ApplyChatStamps16()
    local want = ns.ChatStampValue16(type(ns.db) == "table" and ns.db.chatStamps16 or "game")
    if not want then return false end                          -- ("game": left as the game's settings have it)
    if InCombatLockdown() then
        if ns.AfterFight then ns:AfterFight("Chat timestamps", function() ns:ApplyChatStamps16() end, true) end
        return false
    end
    local Get = (C_CVar and C_CVar.GetCVar) or GetCVar
    local Set = (C_CVar and C_CVar.SetCVar) or SetCVar
    local ok, now = pcall(Get, "showTimestamps")
    if ok and now == want then return true end
    pcall(Set, "showTimestamps", want)
    ns:Print("Chat timestamps changed. Type /reload if older chat windows keep the old ones.")
    return true
end
