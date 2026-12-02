local _, ns = ...

-- Where the typing bar goes relative to the chat box: which of its edges meets which edge of the chat
-- box, a word for the self-check, and the gap between them.
function ns.ChatEditPlace(above)
    if above then return "BOTTOM", "TOP", "above the chat box", 4 end
    return "TOP", "BOTTOM", "under the chat box", -6
end

-- (13.5.1) The game's chat buttons beside the chat box (the chat menu, with emotes, languages and the
-- game's chat settings, and the channels button) live in chat window 1's button frame. They are hidden
-- with the other windows' unless "Show the chat buttons" (chatButtons) is on; then they are left as the
-- game draws them.
function ns.ChatButtonsShown(i)
    return i == 1 and ns.db and ns.db.chatButtons and true or false
end
-- The switch changed: silence or give back the button frames at once (out of a fight; in one, as soon
-- as it ends). Quiet mode keeps them out of sight while it is on, and puts back what the switch says.
function ns:ApplyChatButtons()
    if not ns.chatButtonsReady then return false end      -- (Chat improvements off: the game's own, untouched)
    if InCombatLockdown() then
        if ns.AfterFight then ns:AfterFight("Show the chat buttons", function() ns:ApplyChatButtons() end, true) end
        return false
    end
    for i = 1, Constants.ChatFrameConstants.MaxChatWindows do
        local bf = _G["ChatFrame" .. i .. "ButtonFrame"]
        if type(bf) == "table" then
            local show = ns.ChatButtonsShown(i)
            if show and rawget(bf, "suiKilled") then ns:Unsilence(bf)
            elseif not show and not rawget(bf, "suiKilled") then ns:Silence(bf) end
            if ns.quietOn and type(ns.quietSaved) == "table" and type(ns.quietSaved.alpha) == "table" then
                ns.quietSaved.alpha[bf] = show and 1 or 0
                pcall(bf.SetAlpha, bf, 0)
            end
        end
    end
    return true
end

ns:NewModule("chat", function()
    ns.chatButtonsReady = true
    -- (14.0) No short channel names and no class colors set from here: writing the game's CHAT_..._GET strings or its
    -- ChatTypeInfo from an add-on taints the chat window's own handler, and a boss's yell (its sender a secret in an
    -- encounter) then stops it with an error. Class-colored names are the game's own setting (chatClassColors, Extras.lua).

    -- Timestamps: switched on once. If you then choose "None" in the game's chat settings, that stays.
    if not ns.db.chatStampsOffered then
        ns.db.chatStampsOffered = true
        local ts = GetCVar("showTimestamps")
        if not ts or ts == "none" then SetCVar("showTimestamps", "%H:%M ") end
    end

    for i = 1, Constants.ChatFrameConstants.MaxChatWindows do
        local chat = _G["ChatFrame" .. i]
        if chat then
            -- Hide the clutter buttons (invisible and unclickable, without hooking or hiding them).
            -- (13.5.1) "Show the chat buttons" keeps chat window 1's: the chat menu and the channels.
            if not ns.ChatButtonsShown(i) then ns:Silence(_G["ChatFrame" .. i .. "ButtonFrame"]) end

            -- Mouse wheel scroll: Shift = top/bottom, Ctrl = faster
            chat:EnableMouseWheel(true)
            chat:SetScript("OnMouseWheel", function(self, delta)
                if IsShiftKeyDown() then
                    if delta > 0 then self:ScrollToTop() else self:ScrollToBottom() end
                else
                    local n = IsControlKeyDown() and 5 or 2
                    for _ = 1, n do
                        if delta > 0 then self:ScrollUp() else self:ScrollDown() end
                    end
                end
            end)

            chat:SetFading(true)
            chat:SetTimeVisible(25)
            chat:SetFadeDuration(3)

            -- Arrow keys work in the typing bar without holding Alt. The bar sits under the chat box, where
            -- the game puts it. Above the chat box it lies over the chat tabs, which then can't be clicked
            -- while you type, so that is only done if "Chat: typing bar above the chat" is chosen.
            local eb = _G["ChatFrame" .. i .. "EditBox"]
            if eb then
                eb:SetAltArrowKeyMode(false)
                if i == 1 then
                    local point, anchor, side, gap = ns.ChatEditPlace(ns.db.chatEditTop)
                    eb:ClearAllPoints()
                    eb:SetPoint(point .. "LEFT", chat, anchor .. "LEFT", -5, gap)
                    eb:SetPoint(point .. "RIGHT", chat, anchor .. "RIGHT", 5, gap)
                    ns.chatEditState = side
                end
            end
        end
    end
end)
