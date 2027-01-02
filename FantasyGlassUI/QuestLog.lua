local _, ns = ...

-- (17.0) The quest log's inner spacing: 16.x's numbers, on 17.0's grid while following (Look17.lua ns.Inset17).
-- The window (820 x 540), the two columns and the buttons keep their sizes; the lists fill what the insets leave.
local SPACE16 = {
    titleX = { "pad", 16 }, titleY = { "title", 14 }, countGap = { "pad", 14 }, close = { "edge", 10 },
    rule = { "row", 38 }, top = { "top", 52 }, side = { "pad", 12 }, right = { "pad", 14 }, bottom = { "pad", 14 },
    block = { "block", 28 }, buttonGap = { "space", 8 }, rowText = { "space", 6 }, rowIndent = { "header", 16 },
    titleGap = { "gap", 2 }, para = { "para", 14 }, headGap = { "gap", 4 }, tail = { "space", 8 }, end_ = { "pad", 10 },
}
ns.SPACING16 = rawget(ns, "SPACING16") or {}
ns.SPACING16.questLog = SPACE16
local function Sp(name) local e = SPACE16[name]; return ns.Inset17 and ns.Inset17(e[1], e[2]) or e[2] end
local W, H, SPLIT, DETAIL = 820, 540, 298, 312                    -- (the size, the rule between the columns, the details' left)

ns:NewModule("questLog", function()
    local QL = C_QuestLog
    if not (QL and QL.GetNumQuestLogEntries and QL.GetInfo and QL.GetTitleForQuestID) then
        ns:Print("This game client does not hand its quest log to add-ons, so the game's own quest log stays.")
        return
    end

    local th, FONT = ns.theme, ns.FONT

    local frame = CreateFrame("Frame", "FantasyGlassUIQuestLog", UIParent, ns.template)
    if ns.WindowThemeMark then ns.WindowThemeMark(frame, "quests") end   -- (14.0) a theme lent to this window (/fgui windowtheme)
    frame:SetSize(W, H)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("HIGH")
    frame:SetBackdrop(ns.BACKDROP)
    ns:Paint(frame, "SetBackdropColor", "window", 0.96)
    ns:Paint(frame, "SetBackdropBorderColor", "@border", 1)
    ns:Dress(frame)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    ns:KeepPlace(frame, "QuestLog")
    frame:Hide()
    ns.GameInsert(UISpecialFrames, "UISpecialFrames", "FantasyGlassUIQuestLog")

    local title = frame:CreateFontString(nil, "OVERLAY")
    ns:Font(title, 20, true)
    title:SetText(ns:Tr("Quest log"))
    ns:Paint(title, "SetTextColor", "@accent")
    local count = frame:CreateFontString(nil, "OVERLAY")
    ns:Font(count, 12)
    ns:Paint(count, "SetTextColor", "dim")

    local close = ns:CreateButton(frame, "X", 24, 24, function() frame:Hide() end)

    local split = frame:CreateTexture(nil, "ARTWORK")          -- (the rule between the two columns)
    split:SetTexture(ns.FLAT)
    ns:Paint(split, "SetVertexColor", "@accent", 0.6)
    split:SetWidth(1)
    local div = ns:Divider(frame, 12)

    -- Left: quest list -------------------------------------------------------------------------------
    local listScroll, listContent = ns:CreateScroll(frame, 270)

    -- Right: details ---------------------------------------------------------------------------------
    local detScroll, det = ns:CreateScroll(frame, 480)

    -- (17.0) the header and the columns, on 16.x's spacing or 17.0's grid (the buttons: PlaceButtons, below)
    local function PlaceFrame()
        local top, bottom = Sp("top"), Sp("bottom")
        title:ClearAllPoints(); title:SetPoint("TOPLEFT", Sp("titleX"), -Sp("titleY"))
        count:ClearAllPoints(); count:SetPoint("LEFT", title, "RIGHT", Sp("countGap"), 0)
        close:ClearAllPoints(); close:SetPoint("TOPRIGHT", -Sp("close"), -Sp("close"))
        div:ClearAllPoints()
        div:SetPoint("TOPLEFT", 40, -Sp("rule"))
        div:SetPoint("TOPRIGHT", -40, -Sp("rule"))
        split:ClearAllPoints()
        split:SetPoint("TOPLEFT", SPLIT, -top)
        split:SetPoint("BOTTOMLEFT", SPLIT, bottom)
        listScroll:ClearAllPoints()
        listScroll:SetPoint("TOPLEFT", Sp("side"), -top)
        listScroll:SetSize(SPLIT - 10 - Sp("side"), H - top - bottom)
        detScroll:ClearAllPoints()
        detScroll:SetPoint("TOPLEFT", DETAIL, -top)
        detScroll:SetSize(W - DETAIL - Sp("right"), H - top - (bottom + 26 + Sp("block")))
    end
    PlaceFrame()

    local function FS(size, r, g, b)
        local fs = det:CreateFontString(nil, "OVERLAY")
        ns:Font(fs, size)
        fs:SetJustifyH("LEFT")
        fs:SetJustifyV("TOP")
        fs:SetWidth(476)
        fs:SetTextColor(r or 1, g or 1, b or 1)
        return fs
    end
    local dTitle = FS(18)
    local dLevel = FS(12)
    local hObj, dObj = FS(13), FS(12)
    local hDesc, dDesc = FS(13), FS(12)
    local hRew, dRew = FS(13), FS(12)
    ns:Font(dTitle, 20, true)
    ns:Paint(dTitle, "SetTextColor", "@accent")               -- (painted, so a new theme or accent shows at once)
    ns:Paint(dLevel, "SetTextColor", "dim")
    for _, h in ipairs({ hObj, hDesc, hRew }) do ns:Font(h, 14, true); ns:Paint(h, "SetTextColor", "@accent") end
    for _, d in ipairs({ dObj, dDesc, dRew }) do ns:Paint(d, "SetTextColor", "text") end

    local function Layout()
        local y = 0
        local function put(fs, gap)
            local txt = fs:GetText()
            if txt and txt ~= "" then
                fs:ClearAllPoints()
                fs:SetPoint("TOPLEFT", det, "TOPLEFT", 0, -y)
                fs:Show()
                y = y + fs:GetStringHeight() + (gap or 8)
            else
                fs:Hide()
            end
        end
        local para, head = Sp("para"), Sp("headGap")
        put(dTitle, Sp("titleGap")); put(dLevel, para)
        put(hObj, head); put(dObj, para)
        put(hDesc, head); put(dDesc, para)
        put(hRew, head); put(dRew, Sp("tail"))
        detScroll:SetContentHeight(y + Sp("end_"))
        detScroll:SetVerticalScroll(0)
    end

    -- State -------------------------------------------------------------------------------------------
    local rows, collapsed, selectedID = {}, {}, nil
    local ShowDetails, Rebuild

    local function FindInfo(questID)
        local idx = QL.GetLogIndexForQuestID and QL.GetLogIndexForQuestID(questID)
        return idx and QL.GetInfo(idx)
    end

    local function Tracked(id)
        return QL.GetQuestWatchType and QL.GetQuestWatchType(id) ~= nil
    end

    local function LevelColor(level)
        if GetQuestDifficultyColor and level then
            local c = GetQuestDifficultyColor(level)
            if c then return c.r, c.g, c.b end
        end
        return 1, 0.82, 0
    end

    local function RewardsText(id)
        local r = {}
        pcall(function()
            local xp = GetQuestLogRewardXP and GetQuestLogRewardXP(id)
            if xp and xp > 0 then r[#r + 1] = format(ns:Tr("%s experience"), "|cffffffff" .. xp .. "|r") end
            local money = GetQuestLogRewardMoney and GetQuestLogRewardMoney(id)
            if money and money > 0 then
                r[#r + 1] = ns:Coins(money)
            end
            local n = GetNumQuestLogRewards and GetNumQuestLogRewards(id) or 0
            for i = 1, n do
                local name, tex, num = GetQuestLogRewardInfo(i, id)
                if name then r[#r + 1] = format("|T%s:14|t %s%s", tex or "", name, (num and num > 1) and (" x" .. num) or "") end
            end
            local c = GetNumQuestLogChoices and GetNumQuestLogChoices(id, true) or 0
            if c > 0 then
                r[#r + 1] = "|cffb5a585" .. ns:Tr("Choose one:") .. "|r"
                for i = 1, c do
                    local name, tex, num = GetQuestLogChoiceInfo(i)
                    if name then r[#r + 1] = format("   |T%s:14|t %s%s", tex or "", name, (num and num > 1) and (" x" .. num) or "") end
                end
            end
        end)
        return table.concat(r, "\n")
    end

    -- Action buttons ----------------------------------------------------------------------------------
    local btnTrack, btnMap, btnShare, btnAbandon
    local abandonToken = 0

    btnTrack = ns:CreateButton(frame, "Track", 110, 26, function()
        if not selectedID then return end
        if Tracked(selectedID) then QL.RemoveQuestWatch(selectedID) else QL.AddQuestWatch(selectedID) end
        Rebuild(); ShowDetails(selectedID)
    end)
    ns:ButtonTip(btnTrack, "Show this quest in the quest tracker, or take it off.")

    btnMap = ns:CreateButton(frame, "Show on map", 110, 26, function()
        if not selectedID then return end
        if C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then C_SuperTrack.SetSuperTrackedQuestID(selectedID) end
        if InCombatLockdown() then                               -- (the game does not let an add-on open the map in a fight)
            ns:Print("The quest is tracked. The map can't be opened for you in combat: press M.")
            return
        end
        if QuestMapFrame_OpenToQuestDetails then pcall(QuestMapFrame_OpenToQuestDetails, selectedID)
        elseif ToggleWorldMap then ToggleWorldMap() end
    end)
    ns:ButtonTip(btnMap, "Open the map at this quest and point your arrow to it.")

    btnShare = ns:CreateButton(frame, "Share", 80, 26, function()
        if not selectedID then return end
        if not IsInGroup() then
            ns:Print("Join a group first: quests are shared with your group.")
        elseif not (QL.IsPushableQuest and QL.IsPushableQuest(selectedID)) then
            ns:Print("This quest can't be shared.")
        else
            QL.SetSelectedQuest(selectedID)
            if QuestLogPushQuest then QuestLogPushQuest() end
        end
    end)
    ns:ButtonTip(btnShare, "Offer this quest to your group.")

    btnAbandon = ns:CreateButton(frame, "Abandon", 110, 26, function(self)
        if not selectedID then return end
        if self.armed then
            self.armed = false
            self.text:SetText(ns:Tr("Abandon"))
            QL.SetSelectedQuest(selectedID)
            QL.SetAbandonQuest()
            QL.AbandonQuest()
            selectedID = nil
        else
            self.armed = true
            self.text:SetText(ns:SignalHex("bad") .. ns:Tr("Click to confirm") .. "|r")
            abandonToken = abandonToken + 1
            local token = abandonToken
            ns:After(4, function()
                if token == abandonToken and btnAbandon.armed then
                    btnAbandon.armed = false
                    btnAbandon.text:SetText(ns:Tr("Abandon"))
                end
            end)
        end
    end)
    ns:ButtonTip(btnAbandon, "Give up this quest. Click twice: the first click only asks.")
    local function PlaceButtons()
        local bottom, gap = Sp("bottom"), Sp("buttonGap")
        btnTrack:ClearAllPoints(); btnTrack:SetPoint("BOTTOMLEFT", DETAIL, bottom)
        btnMap:ClearAllPoints(); btnMap:SetPoint("LEFT", btnTrack, "RIGHT", gap, 0)
        btnShare:ClearAllPoints(); btnShare:SetPoint("LEFT", btnMap, "RIGHT", gap, 0)
        btnAbandon:ClearAllPoints(); btnAbandon:SetPoint("BOTTOMRIGHT", -Sp("right"), bottom)
    end
    PlaceButtons()

    -- Details -----------------------------------------------------------------------------------------
    function ShowDetails(id)
        selectedID = id
        if not id then
            dTitle:SetText("")
            dLevel:SetText(ns:Tr("Select a quest from the list."))
            hObj:SetText(""); dObj:SetText(""); hDesc:SetText(""); dDesc:SetText(""); hRew:SetText(""); dRew:SetText("")
            Layout()
            return
        end
        pcall(QL.SetSelectedQuest, id)
        local info = FindInfo(id)
        local complete = QL.IsComplete and QL.IsComplete(id)
        dTitle:SetText(QL.GetTitleForQuestID(id) or "")
        local lvl = info and info.questLevel
        dLevel:SetText(((lvl and lvl > 0) and format(ns:Tr("Level %d"), lvl) or "") .. (complete and ("   " .. ns:SignalHex("good") .. ns:Tr("Ready to turn in") .. "|r") or ""))

        local lines = {}
        for _, o in ipairs(QL.GetQuestObjectives(id) or {}) do
            if o.text and o.text ~= "" then
                lines[#lines + 1] = (o.finished and ns:SignalHex("good") or "|cffddd2b8") .. "- " .. o.text .. "|r"
            end
        end
        hObj:SetText(ns:Tr("Objectives"))
        dObj:SetText(#lines > 0 and table.concat(lines, "\n") or ("|cffb5a585" .. ns:Tr("None") .. "|r"))

        local ok, desc = pcall(GetQuestLogQuestText)
        hDesc:SetText(ns:Tr("Description"))
        dDesc:SetText((ok and desc) or "")

        local rew = RewardsText(id)
        hRew:SetText(rew ~= "" and ns:Tr("Rewards") or "")
        dRew:SetText(rew)

        btnTrack.text:SetText(ns:Tr(Tracked(id) and "Untrack" or "Track"))
        Layout()
    end

    -- List ----------------------------------------------------------------------------------------------
    local function OnRowClick(self)
        if self.header then
            collapsed[self.header] = not collapsed[self.header]
            Rebuild()
        else
            ShowDetails(self.questID)
            Rebuild()
        end
    end

    local function GetRow(i)
        if rows[i] then return rows[i] end
        local b = CreateFrame("Button", nil, listContent)
        b:SetSize(268, 22)
        b.bg = b:CreateTexture(nil, "BACKGROUND")
        b.bg:SetAllPoints()
        b.bg:SetTexture(ns.FLAT)
        b.bg:SetVertexColor(1, 1, 1, 0)
        b.text = b:CreateFontString(nil, "OVERLAY")
        ns:Font(b.text, 12)
        b.text:SetJustifyH("LEFT")
        b.text:SetWordWrap(false)
        b.text:SetPoint("LEFT", Sp("rowText"), 0)
        b.text:SetPoint("RIGHT", -20, 0)
        b.mark = b:CreateTexture(nil, "OVERLAY")
        b.mark:SetSize(8, 8)
        b.mark:SetPoint("RIGHT", -8, 0)
        b.mark:SetTexture(ns.FLAT)
        ns:Paint(b.mark, "SetVertexColor", "@accent", 1)
        b.pick = b:CreateTexture(nil, "ARTWORK")                -- (14.0) the selected quest's marker, in the second accent (secondAccent)
        b.pick:SetTexture(ns.FLAT)
        b.pick:SetWidth(2)
        b.pick:SetPoint("TOPLEFT", 0, -2); b.pick:SetPoint("BOTTOMLEFT", 0, 2)
        ns:Paint(b.pick, "SetVertexColor", "@second", 1)
        b.pick:Hide()
        b:SetScript("OnEnter", function(self) if not self.selected and not self.header then ns:Unpaint(self.bg, "SetVertexColor"); self.bg:SetVertexColor(1, 1, 1, 0.06) end end)
        b:SetScript("OnLeave", function(self) if not self.selected and not self.header then ns:Unpaint(self.bg, "SetVertexColor"); self.bg:SetVertexColor(1, 1, 1, 0) end end)
        b:SetScript("OnClick", OnRowClick)
        rows[i] = b
        return b
    end

    function Rebuild()
        local num, numQuests = QL.GetNumQuestLogEntries()
        local groups, cur = {}, nil
        for i = 1, num do
            local info = QL.GetInfo(i)
            if info and not info.isHidden and not info.isTask then
                if info.isHeader then
                    cur = { title = info.title, quests = {} }
                    groups[#groups + 1] = cur
                else
                    if not cur then cur = { title = ns:Tr("Other"), quests = {} }; groups[#groups + 1] = cur end
                    cur.quests[#cur.quests + 1] = info
                end
            end
        end

        local list = {}
        local firstQuest
        for _, g in ipairs(groups) do
            if #g.quests > 0 then
                list[#list + 1] = { header = g.title, n = #g.quests }
                if not collapsed[g.title] then
                    for _, q in ipairs(g.quests) do
                        list[#list + 1] = { quest = q }
                        firstQuest = firstQuest or q.questID
                    end
                end
            end
        end

        for i = 1, math.max(#list, #rows) do
            local b, e = GetRow(i), list[i]
            if e then
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT", listContent, "TOPLEFT", 0, -(i - 1) * 22)
                if e.header then
                    b.header, b.questID, b.selected = e.header, nil, false
                    b.text:SetText((collapsed[e.header] and "+ " or "- ") .. e.header .. "  |cff9c8c6c(" .. e.n .. ")|r")
                    ns:Paint(b.text, "SetTextColor", "@second")         -- (14.0: a zone heading, the second accent with that switch)
                    b.text:SetPoint("LEFT", Sp("rowText"), 0)
                    if ns.HeaderRowWash then ns.HeaderRowWash(b.bg) else b.bg:SetVertexColor(1, 1, 1, 0.03) end   -- (14.0: the lighter header band)
                    b.mark:Hide()
                    b.pick:Hide()
                else
                    local q = e.quest
                    b.header, b.questID = nil, q.questID
                    b.selected = (q.questID == selectedID)
                    local done = QL.IsComplete and QL.IsComplete(q.questID)
                    local lvl = q.questLevel
                    b.text:SetText(((lvl and lvl > 0) and ("[" .. lvl .. "] ") or "") .. (q.title or "?") .. (done and ("  " .. ns:SignalHex("good") .. ns:Tr("Done") .. "|r") or ""))
                    b.text:SetTextColor(LevelColor(lvl))
                    b.text:SetPoint("LEFT", Sp("rowIndent"), 0)
                    ns:Paint(b.bg, "SetVertexColor", "@second", b.selected and 0.25 or 0)   -- (14.0: the selected row in the second accent with that switch)
                    b.pick:SetShown(b.selected and ns.SecondAccentOn ~= nil and ns.SecondAccentOn())
                    if Tracked(q.questID) then b.mark:Show() else b.mark:Hide() end
                end
                b:Show()
            else
                b:Hide()
            end
        end
        listScroll:SetContentHeight(#list * 22 + 4)

        local maxQ = QL.GetMaxNumQuestsCanAccept and QL.GetMaxNumQuestsCanAccept() or 25
        count:SetText((numQuests or 0) .. " / " .. maxQ)
        return firstQuest
    end

    local function Open(questID)
        pcall(function()
            for i = (QL.GetNumQuestLogEntries()), 1, -1 do        -- make sure no zone is collapsed in Blizzard's log
                local info = QL.GetInfo(i)
                if info and info.isHeader and info.isCollapsed and QL.ExpandQuestHeader then QL.ExpandQuestHeader(i) end
            end
        end)
        local first = Rebuild()
        if questID then selectedID = questID
        elseif not selectedID or not FindInfo(selectedID) then selectedID = first end
        ShowDetails(selectedID)
        Rebuild()
        frame:Show()
    end

    function ns:ToggleQuestLog(questID)
        if frame:IsShown() and not questID then frame:Hide() else Open(questID) end
    end
    function ns:OpenQuestLog(questID) Open(questID) end

    -- Keep in sync --------------------------------------------------------------------------------------
    local f = CreateFrame("Frame")
    for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_WATCH_LIST_CHANGED", "QUEST_ACCEPTED", "QUEST_REMOVED" }) do
        pcall(f.RegisterEvent, f, e)
    end
    f:SetScript("OnEvent", ns:Safe("Quest log", function()
        if not frame:IsShown() then return end
        Rebuild()
        if selectedID and FindInfo(selectedID) then ShowDetails(selectedID) else ShowDetails(nil) end
    end))

    -- Take over the default "L" / micro-menu quest log
    if ToggleQuestLog then
        hooksecurefunc("ToggleQuestLog", ns:Safe("Quest log", function()
            if WorldMapFrame and WorldMapFrame:IsShown() and not InCombatLockdown() then      -- (in a fight the game's own stays)
                HideUIPanel(WorldMapFrame)
                ns:ToggleQuestLog()
            end
        end))
    end

    -- (17.0) laid out again when the spacing worn changes (out of a fight)
    if ns.OnSpacing17 then
        ns.OnSpacing17("quest log", function()
            PlaceFrame(); PlaceButtons()
            if frame:IsShown() then Rebuild(); ShowDetails(selectedID) end
        end)
    end

    SLASH_FANTASYGLASSUIQL1 = "/ql"
    SLASH_FANTASYGLASSUIQL2 = "/quests"
    ns.GameSet(SlashCmdList, "SlashCmdList", "FANTASYGLASSUIQL", function() ns:ToggleQuestLog() end)
end)
