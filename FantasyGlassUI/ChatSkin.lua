local _, ns = ...

-- Chat look. Everything is painted on the chat frame's own background layer, so it always sits
-- behind the text, and its strength is adjustable (Layout tab: "Chat background").
ns:NewModule("chatSkin", function()
    local tabParts = { "Left", "Middle", "Right", "SelectedLeft", "SelectedMiddle", "SelectedRight",
                       "HighlightLeft", "HighlightMiddle", "HighlightRight",
                       "ActiveLeft", "ActiveMiddle", "ActiveRight" }
    local editParts = { "Left", "Mid", "Right", "FocusLeft", "FocusMid", "FocusRight" }
    local fills = {}

    local function Hide(tex) if tex and tex.SetAlpha then tex:SetAlpha(0) end end

    -- (17.0) chat's backing `backing` px beyond the words (out: -1), the typing bar's plate `editFill` px in (1):
    -- 16.x's numbers, or 17.0's grid while following (Chat.lua ns.ChatSpace16, Look17.lua ns.Inset17)
    -- (its rim, ns:Outline's four lines: top, bottom, left, right, on the same inset)
    local placed = {}
    local function PlaceFill(t, name, dir, rim)
        local d = (ns.ChatSpace16 and ns.ChatSpace16(name) or (name == "backing" and 4 or 2)) * dir
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", d, -d)
        t:SetPoint("BOTTOMRIGHT", -d, d)
        if type(rim) == "table" and #rim == 4 then
            local top, bottom, left, right = rim[1], rim[2], rim[3], rim[4]
            for _, l in ipairs(rim) do l:ClearAllPoints() end
            top:SetPoint("TOPLEFT", d, -d); top:SetPoint("TOPRIGHT", -d, -d)
            bottom:SetPoint("BOTTOMLEFT", d, d); bottom:SetPoint("BOTTOMRIGHT", -d, d)
            left:SetPoint("TOPLEFT", d, -d); left:SetPoint("BOTTOMLEFT", d, d)
            right:SetPoint("TOPRIGHT", -d, -d); right:SetPoint("BOTTOMRIGHT", -d, d)
        end
        placed[t] = { name, dir, rim }
    end
    if ns.OnSpacing17 then
        ns.OnSpacing17("chat: backing", function() for t, p in pairs(placed) do PlaceFill(t, p[1], p[2], p[3]) end end)
    end

    local function Strength()
        local v = tonumber(ns.db.chatBg) or 25
        if ns.GlassStrength17 and v > 0 then v = ns.GlassStrength17(v, 55) end   -- (17.0: glass you can read on, unless chat's background is off)
        return math.max(0, math.min(100, v)) / 100
    end

    -- the edit box rim takes the color of the channel you are typing in
    local RimColor = ns:Safe("Chat edit box", function(eb)
        if not eb.suiRim then return end
        local t = eb:GetAttribute("chatType")
        if t == "CHANNEL" then t = "CHANNEL" .. (eb:GetAttribute("channelTarget") or "") end
        local info = t and ChatTypeInfo[t]
        if info then eb.suiRim:SetColor(info.r, info.g, info.b, 1) end
    end)

    for i = 1, Constants.ChatFrameConstants.MaxChatWindows do
        local chat = _G["ChatFrame" .. i]
        if chat then
            -- our own tint, 4px larger than the text area
            local fill = chat:CreateTexture(nil, "BACKGROUND", nil, -8)
            fill:SetTexture(ns.FLAT)
            fill:SetVertexColor(ns:Role("@bg", Strength(), chat))     -- (14.0: by role, so it stays dark on a light theme)
            fills[#fills + 1] = fill
            local er, eg, eb0 = ns:Role("@border", nil, chat)
            local rim = ns:Outline(chat, -4, er, eg, eb0, 0.55, "BACKGROUND")
            fill.rim = rim
            PlaceFill(fill, "backing", -1, rim)
            chat.suiChatFill = fill                          -- (14.0: Starcut cuts its corners, GameWindows.lua)

            -- Blizzard paints its own dark sheet behind chat; two sheets on top of each other is what made it too dark
            -- (emptied rather than faded, because the game animates that sheet's opacity whenever you hover chat)
            for _, sheet in ipairs({ _G["ChatFrame" .. i .. "Background"], chat.Background }) do
                if type(sheet) == "table" and sheet.SetTexture then pcall(sheet.SetTexture, sheet, nil) end
            end

            -- lettering with a firmer shadow so it reads over bright scenery too
            if chat.SetShadowOffset then
                chat:SetShadowOffset(1, -1)
                chat:SetShadowColor(0, 0, 0, 1)
            end

            local tab = _G["ChatFrame" .. i .. "Tab"]
            if tab then
                for _, part in ipairs(tabParts) do
                    Hide(tab[part]); Hide(_G["ChatFrame" .. i .. "Tab" .. part])
                end
                local text = tab.Text or _G["ChatFrame" .. i .. "TabText"]
                if text and text.SetFont then ns:Font(text, 12) end
                if ns.StarcutChatTab then pcall(ns.StarcutChatTab, ns, tab, text) end     -- (14.0, Starcut idea 16: on a pointed plate)
            end

            local eb = _G["ChatFrame" .. i .. "EditBox"]
            if eb then
                for _, part in ipairs(editParts) do
                    Hide(eb[part]); Hide(_G["ChatFrame" .. i .. "EditBox" .. part])
                end
                local ebFill = eb:CreateTexture(nil, "BACKGROUND", nil, -8)
                ebFill:SetTexture(ns.FLAT)
                ns:Paint(ebFill, "SetVertexColor", "@bg", 0.85)
                eb.suiFill = ebFill                          -- (14.0: Starcut cuts its corners, GameWindows.lua)
                local er, eg, eb0 = ns:Role("@border", nil, eb)
                eb.suiRim = ns:Outline(eb, 2, er, eg, eb0, 1, "BACKGROUND")
                PlaceFill(ebFill, "editFill", 1, eb.suiRim)
                if eb.UpdateHeader then hooksecurefunc(eb, "UpdateHeader", RimColor) end   -- (the game calls the box's own method)
            end
        end
    end

    -- (14.0, Starcut idea 16) the open chat tab's plate has its rim in the accent: the game says which, as it colors its tabs
    if hooksecurefunc and type(_G.FCFTab_UpdateColors) == "function" and ns.StarcutChatTabPick then
        pcall(hooksecurefunc, "FCFTab_UpdateColors", function(tab, selected) pcall(ns.StarcutChatTabPick, tab, selected) end)
    end

    -- live adjustment from the options slider
    function ns:SetChatBackground(percent)
        ns.db.chatBg = percent
        for _, fill in ipairs(fills) do
            fill:SetVertexColor(ns:Role("@bg", Strength(), fill))    -- (14.0) the game's chat: its dark palette on a light theme
            local er, eg, eb0 = ns:Role("@border", nil, fill)
            fill.rim:SetColor(er, eg, eb0, Strength() > 0 and 0.55 or 0)
        end
    end
    ns:SetChatBackground(ns.db.chatBg or 25)
    ns:OnTheme(function() ns:SetChatBackground(ns.db.chatBg or 25) end)

end)
