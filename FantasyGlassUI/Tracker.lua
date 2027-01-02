local _, ns = ...

-- (17.0) The quest tracker's inner spacing: 16.x's numbers, on 17.0's grid while following (Look17.lua
-- ns.Inset17). Its width and the quest-item buttons' size stay; the secure item buttons still move only out of
-- a fight (Update), and the tracker frame itself only changes size between fights (SetTrackerHeight).
local SPACE16 = {
    headerX = { "space", 8 }, rule = { "pad", 10 }, rowX = { "space", 8 }, objIndent = { "space", 8 },
    titleGap = { "gap", 2 }, questGap = { "space", 6 },
}
ns.SPACING16 = rawget(ns, "SPACING16") or {}
ns.SPACING16.tracker = SPACE16
local function Sp(name) local e = SPACE16[name]; return ns.Inset17 and ns.Inset17(e[1], e[2]) or e[2] end

ns:NewModule("questTracker", function()
    local QL = C_QuestLog
    if not (QL and QL.GetNumQuestWatches and QL.GetQuestIDForQuestWatchIndex and QL.GetQuestObjectives) then
        ns:Print("This game client does not hand its quests to add-ons, so the game's own quest tracker stays.")
        return
    end

    local th, FONT = ns.theme, ns.FONT
    local W = 250
    local blizz = _G.ObjectiveTrackerFrame

    local tracker = CreateFrame("Frame", "FantasyGlassUITracker", UIParent, ns.template)
    tracker:SetSize(W + 16, 40)
    tracker:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -12, -300)
    tracker:SetFrameStrata("LOW")
    tracker:SetFrameLevel(3)
    -- The tracker holds the quest-item buttons, and those are secure (they use an item). The game
    -- does not let an add-on resize, show or hide the frame a secure button sits in during combat,
    -- and quests update all through a fight. So the part that grows and shrinks with the list - the
    -- panel you see - is a frame of its own behind the tracker, which may change at any time, and
    -- the tracker itself is only resized between fights.
    local body = CreateFrame("Frame", nil, tracker, ns.template)
    body:SetFrameLevel(2)
    body:SetPoint("TOPLEFT", tracker, "TOPLEFT", 0, 0)
    body:SetPoint("TOPRIGHT", tracker, "TOPRIGHT", 0, 0)
    body:SetHeight(40)
    body:EnableMouse(false)
    body:SetBackdrop(ns.BACKDROP)
    ns:Paint(body, "SetBackdropColor", "bg2", ns.GlassStrength17 and ns.GlassStrength17(55, 78) / 100 or 0.55)   -- (17.0: firmer glass)
    ns:Paint(body, "SetBackdropBorderColor", "@border", 0.8)
    body.sui17Panel = "lite"                     -- (17.0: its corners and edge while following, Look17.lua)
    ns:Dress(body, true)
    local function SetTrackerHeight(h)
        body:SetHeight(h)
        if not ns:Locked(tracker) then tracker:SetHeight(h) end      -- (a fight ending redraws the list, which catches this up)
    end
    ns.trackerTest = { tracker = tracker, body = body, SetHeight = SetTrackerHeight }

    -- Header -------------------------------------------------------------------------------
    local header = CreateFrame("Button", nil, tracker)
    header:SetPoint("TOPLEFT", tracker, "TOPLEFT", 0, 0)
    header:SetPoint("TOPRIGHT", tracker, "TOPRIGHT", 0, 0)
    header:SetHeight(24)
    header.text = header:CreateFontString(nil, "OVERLAY")
    ns:Font(header.text, 15, true)
    ns:Paint(header.text, "SetTextColor", "@accent")
    header.fold = header:CreateFontString(nil, "OVERLAY")
    ns:Font(header.fold, 12)
    if ns.StarcutTrackerHeader then pcall(ns.StarcutTrackerHeader, ns, header) end     -- (14.0, Starcut idea 17: the header on a pointed plate)
    local line = ns:Divider(tracker, 10)
    local function PlaceHeader()                             -- (our own header and rule: never secure)
        header.text:ClearAllPoints(); header.text:SetPoint("LEFT", Sp("headerX"), 0)
        header.fold:ClearAllPoints(); header.fold:SetPoint("RIGHT", -Sp("headerX"), 0)
        line:ClearAllPoints()
        line:SetPoint("TOPLEFT", tracker, "TOPLEFT", Sp("rule"), -20)
        line:SetPoint("TOPRIGHT", tracker, "TOPRIGHT", -Sp("rule"), -20)
    end
    PlaceHeader()

    local collapsed = false
    local MarkDirty

    -- Pools -----------------------------------------------------------------------------------
    local titles, lines, items = {}, {}, {}

    local function OpenQuest(id)
        if ns.OpenQuestLog then ns:OpenQuestLog(id)
        elseif QuestMapFrame_OpenToQuestDetails then QuestMapFrame_OpenToQuestDetails(id) end
    end

    local function TitleClick(self, button)
        local id = self.questID
        if not id then return end
        if IsShiftKeyDown() then
            QL.RemoveQuestWatch(id)
        elseif button == "RightButton" then
            if C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then C_SuperTrack.SetSuperTrackedQuestID(id) end
        else
            OpenQuest(id)
        end
    end

    local function GetTitle(i)
        if titles[i] then return titles[i] end
        local b = CreateFrame("Button", nil, tracker)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b.text = b:CreateFontString(nil, "OVERLAY")
        ns:Font(b.text, 12)
        b.text:SetJustifyH("LEFT")
        b.text:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
        b.mark = b:CreateTexture(nil, "OVERLAY")
        b.mark:SetTexture(ns.FLAT)
        ns:Paint(b.mark, "SetVertexColor", "@accent", 1)
        b.mark:SetWidth(2)
        b.mark:SetPoint("TOPRIGHT", b, "TOPLEFT", -4, 0)
        b.mark:SetPoint("BOTTOMRIGHT", b, "BOTTOMLEFT", -4, 0)
        b:SetScript("OnClick", TitleClick)
        b:SetScript("OnEnter", function(self) self.text:SetAlpha(0.75) end)
        b:SetScript("OnLeave", function(self) self.text:SetAlpha(1) end)
        titles[i] = b
        return b
    end

    -- (14.5, idea 197) a zone's heading: click it to fold that zone
    local zoneHeads = {}
    local function GetZoneHead(i)
        if zoneHeads[i] then return zoneHeads[i] end
        local b = CreateFrame("Button", nil, tracker)
        b:SetHeight(16)
        b.text = b:CreateFontString(nil, "OVERLAY")
        ns:Font(b.text, 11, true)
        b.text:SetJustifyH("LEFT")
        b.text:SetPoint("LEFT", b, "LEFT", 0, 0)
        b.text:SetPoint("RIGHT", b, "RIGHT", 0, 0)
        ns:Paint(b.text, "SetTextColor", "dim")
        b:SetScript("OnClick", function(self) ns:TrackerToggleZone(self.zone); MarkDirty() end)
        b:SetScript("OnEnter", function(self) self.text:SetAlpha(0.75) end)
        b:SetScript("OnLeave", function(self) self.text:SetAlpha(1) end)
        zoneHeads[i] = b
        return b
    end
    ns.trackerZoneHeads = zoneHeads

    local function GetLine(i)
        if lines[i] then return lines[i] end
        local fs = tracker:CreateFontString(nil, "OVERLAY")
        ns:Font(fs, 11)
        fs:SetJustifyH("LEFT")
        lines[i] = fs
        return fs
    end

    -- Usable quest-item buttons (secure, only touched out of combat)
    local itemsOK = pcall(function()
        for i = 1, 8 do
            local b = CreateFrame("Button", "FantasyGlassUITrackerItem" .. i, tracker, "SecureActionButtonTemplate")
            b:SetSize(22, 22)
            b:RegisterForClicks("AnyUp", "AnyDown")
            b:SetAttribute("type", "item")
            b.icon = b:CreateTexture(nil, "ARTWORK")
            b.icon:SetAllPoints()
            b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            ns:AddBorder(b, 0, 0, 0, 1)
            if ns.StarcutQuestItem then ns:StarcutQuestItem(b, b.icon)       -- (14.0, Starcut idea 231: the quest item's button as a diamond)
            elseif ns.StarcutSlot then ns:StarcutSlot(b, b.icon) end
            b:Hide()
            items[i] = b
        end
    end)

    local function QuestColor(level, complete)
        if complete then return ns:Signal("good") end
        if GetQuestDifficultyColor and level then
            local c = GetQuestDifficultyColor(level)
            if c then return c.r, c.g, c.b end
        end
        return 1, 0.82, 0
    end

    -- Layout ------------------------------------------------------------------------------------
    local function Update()
        local n = QL.GetNumQuestWatches() or 0
        header.text:SetText(ns:Tr("Quests") .. "  " .. ns.WordsHex() .. n .. "|r")
        header.fold:SetText(collapsed and "+" or "-")

        local combat = InCombatLockdown()
        for _, t in ipairs(titles) do t:Hide() end
        for _, l in ipairs(lines) do l:Hide() end
        for _, z in ipairs(zoneHeads) do z:Hide() end
        if itemsOK and not combat then for _, b in ipairs(items) do b:Hide() end end
        if ns.TrackerBarsReset16 then ns.TrackerBarsReset16(tracker) end     -- (16.0: progress bars, Screen16.lua)

        if collapsed or n == 0 then
            SetTrackerHeight(24)
            return
        end

        local y, ti, li, ii, zi = -32, 0, 0, 0, 0
        local superID = C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID and C_SuperTrack.GetSuperTrackedQuestID()
        local byZone, compact = ns.db.trackerZones == true, ns.db.trackerCompact == true     -- (14.5, idea 197)

        local function DrawQuest(id)
            do
                local logIndex = QL.GetLogIndexForQuestID and QL.GetLogIndexForQuestID(id)
                local info = logIndex and QL.GetInfo(logIndex)
                local complete = QL.IsComplete and QL.IsComplete(id)
                local indent = Sp("rowX")

                -- quest item button
                if itemsOK and not combat and logIndex and GetQuestLogSpecialItemInfo then
                    local link, itemID, _, showWhenComplete = GetQuestLogSpecialItemInfo(logIndex)
                    if link and (not complete or showWhenComplete) and ii < #items then
                        ii = ii + 1
                        local b = items[ii]
                        b:ClearAllPoints()
                        b:SetPoint("TOPLEFT", tracker, "TOPLEFT", Sp("rowX"), y)
                        b:SetAttribute("item", link)
                        local icon = (C_Item and C_Item.GetItemIconByID and itemID and C_Item.GetItemIconByID(itemID))
                                  or select(10, ns:GetItemInfo(link))
                        b.icon:SetTexture(icon)
                        b:Show()
                        indent = 36
                    end
                end

                ti = ti + 1
                local t = GetTitle(ti)
                t.questID = id
                t:ClearAllPoints()
                t:SetPoint("TOPLEFT", tracker, "TOPLEFT", indent, y)
                t:SetWidth(W + 8 - indent)
                t.text:SetWidth(W + 8 - indent)
                local title = QL.GetTitleForQuestID(id) or format(ns:Tr("Quest %d"), id)
                local lvl = info and info.questLevel
                t.text:SetTextColor(ns.ReadableRGB(QuestColor(lvl, complete)))     -- (14.0: deepened on a light theme)
                local reward = ""
                if ns.db.questRewards and ns.QuestRewards then
                    local xp, money = ns:QuestRewards(id)
                    reward = ns.QuestRewardText(xp, money, complete)
                end
                -- (14.5, idea 197) compact: one line, with how many objectives are done; the one you follow keeps its lines
                local short = compact and superID ~= id
                local objs = QL.GetQuestObjectives(id)
                if short and ns.TrackerProgress then
                    local done, total = ns.TrackerProgress(objs)
                    if total > 0 and not complete then reward = reward .. ns.WordsHex() .. format("  %d/%d", done, total) .. "|r" end
                end
                local gem = ""                                   -- (14.0, Starcut idea 253: a gem in the quest's difficulty color)
                if ns.GemDifficulty then
                    local me = UnitLevel and UnitLevel("player")
                    local diff = (type(lvl) == "number" and lvl > 0 and type(me) == "number" and not ns:IsSecret(me)) and (lvl - me) or nil
                    gem = ns.GemDifficulty(diff, complete)
                end
                t.text:SetText(gem .. ((lvl and lvl > 0) and ("[" .. lvl .. "] " .. title) or title) .. reward)
                local h = t.text:GetStringHeight()
                t:SetHeight(h)
                if superID == id then t.mark:Show() else t.mark:Hide() end
                t:Show()
                y = y - h - Sp("titleGap")

                -- objectives
                local any = short                                -- (compact: none, and no "Ready to turn in" line)
                for _, o in ipairs(short and {} or objs or {}) do
                    local text = o.text
                    if o.type == "progressbar" and GetQuestProgressBarPercent then
                        text = (text and text ~= "" and text or ns:Tr("Progress")) .. format(" %d%%", GetQuestProgressBarPercent(id) or 0)
                    end
                    if text and text ~= "" then
                        li = li + 1
                        any = true
                        local fs = GetLine(li)
                        fs:ClearAllPoints()
                        fs:SetPoint("TOPLEFT", tracker, "TOPLEFT", indent + Sp("objIndent"), y)
                        fs:SetWidth(W - indent - 4)
                        if o.finished then ns:Unpaint(fs,"SetTextColor");fs:SetTextColor(ns:Signal("good"))
                        else ns:Paint(fs, "SetTextColor", "text") end
                        fs:SetText("- " .. text)
                        fs:Show()
                        y = y - fs:GetStringHeight() - 1
                        if ns.TrackerBar16 then y = ns.TrackerBar16(tracker, o, id, indent + 16, y, W - indent - 20) end
                    end
                end
                if complete and not any then
                    li = li + 1
                    local fs = GetLine(li)
                    fs:ClearAllPoints()
                    fs:SetPoint("TOPLEFT", tracker, "TOPLEFT", indent + Sp("objIndent"), y)
                    fs:SetWidth(W - indent - 4)
                    ns:Unpaint(fs,"SetTextColor");fs:SetTextColor(ns:Signal("good"))
                    fs:SetText("- " .. ns:Tr("Ready to turn in"))
                    fs:Show()
                    y = y - fs:GetStringHeight() - 1
                end
                y = y - Sp("questGap")
            end
        end
        local entries = {}
        for i = 1, n do
            local id = QL.GetQuestIDForQuestWatchIndex(i)
            if id then
                local zone
                if byZone and ns.QuestZoneOf then zone = ns.QuestZoneOf(QL.GetLogIndexForQuestID and QL.GetLogIndexForQuestID(id)) end
                entries[#entries + 1] = { id = id, zone = zone }
            end
        end
        local groups = (byZone and ns.TrackerGroups) and ns.TrackerGroups(entries) or { { ids = {} } }
        if not (byZone and ns.TrackerGroups) then for _, e in ipairs(entries) do table.insert(groups[1].ids, e.id) end end
        for _, group in ipairs(groups) do
            local closed = false
            if byZone then
                local key = group.zone or "OTHER"
                closed = ns.TrackerZoneClosed(key)
                zi = zi + 1
                local zh = GetZoneHead(zi)
                zh.zone = key
                zh:ClearAllPoints()
                zh:SetPoint("TOPLEFT", tracker, "TOPLEFT", Sp("rowX"), y)
                zh:SetWidth(W)
                zh.text:SetText((closed and "+ " or "- ") .. (group.zone or ns:Tr("Other quests")) .. "  " .. ns.WordsHex() .. #group.ids .. "|r")
                zh:Show()
                y = y - 18
            end
            if not closed then for _, id in ipairs(group.ids) do DrawQuest(id) end end
        end
        SetTrackerHeight(-y + 4)
    end

    -- Fallback: if we ever fail, give the player Blizzard's tracker back ---------------------
    local function Restore()
        ns.trackerFailed = true
        if ns:Locked(tracker) then tracker:SetAlpha(0) else tracker:Hide() end
        ns:Unkill(blizz)
        ns:Print("|cffff4444Something went wrong in the quest tracker, so the game's own tracker is back.|r Type /reload to try ours again.")
    end

    header:SetScript("OnClick", function()
        collapsed = not collapsed
        MarkDirty()
    end)
    function ns:TrackerRefresh() MarkDirty() end

    local f = CreateFrame("Frame", nil, tracker)
    for _, e in ipairs({ "QUEST_WATCH_LIST_CHANGED", "QUEST_LOG_UPDATE", "QUEST_POI_UPDATE", "UNIT_QUEST_LOG_CHANGED",
                         "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "SUPER_TRACKING_CHANGED",
                         "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "BAG_UPDATE_DELAYED" }) do
        pcall(f.RegisterEvent, f, e)
    end
    -- Coalesce event bursts, but do not call an idle OnUpdate on every rendered frame.
    local acc, pending, failed = 0, false, false
    local function Tick(_, elapsed)
        acc = acc + elapsed
        if acc < 0.25 then return end
        pending, acc = false, 0
        f:SetScript("OnUpdate", nil)
        local ok, err = pcall(Update)
        if not ok then
            failed, pending = true, false
            ns:Print(tostring(err))
            Restore()
            f:SetScript("OnUpdate", nil)
        end
    end
    MarkDirty = function()
        if pending or failed then return end
        pending, acc = true, 0
        f:SetScript("OnUpdate", Tick)
    end
    f:SetScript("OnEvent", ns:Guard("Tracker events", MarkDirty))
    ns:OnTheme(MarkDirty) -- completed-objective and difficulty colors follow the current palette
    MarkDirty()
    if ns.OnSpacing17 then ns.OnSpacing17("quest tracker", function() PlaceHeader(); MarkDirty() end) end   -- (17.0)

    -- Hide Blizzard's tracker
    -- (a managed frame: never Hide() it or hook it; make it see-through and unclickable instead)
    ns:Silence(blizz)

    ns:RegisterMovable(tracker, "tracker", "Quest tracker")
end, nil, { "questLog" })
