local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (14.5) Mail and expired auctions: beside the inbox, what is waiting, sorted: sales and their gold, each
-- expired auction with why it did not sell (from what you posted it at and the prices seen since), cancelled
-- and won auctions, letters from players, cash on delivery, and letters about to be returned or deleted.
-- It only reads the inbox: taking it all is the game's own Open All button, which it points to.
------------------------------------------------------------------------------------------
local floor, min = math.floor, math.min
local MAX_LETTERS = 100                       -- (the inbox shows at most this many at once)
local SOON_DAYS = 3                           -- (a letter with fewer days left is called out)

-- The order of the kinds in the list.
ns.MAIL_SORT = { "sold", "expired", "cancelled", "won", "outbid", "player", "cod", "other" }
ns.MAIL_KIND_NAMES = { sold = "Sold", expired = "Expired", cancelled = "Cancelled", won = "Won", outbid = "Outbid",
    player = "From players", cod = "Cash on delivery", other = "Other mail" }

-- The game's subjects as patterns: { sold, expired, cancelled, won, outbid } (missing ones left out).
function ns.MailPatterns()
    local out = {}
    for kind, name in pairs({ sold = "AUCTION_SOLD_MAIL_SUBJECT", expired = "AUCTION_EXPIRED_MAIL_SUBJECT", cancelled = "AUCTION_REMOVED_MAIL_SUBJECT",
        won = "AUCTION_WON_MAIL_SUBJECT", outbid = "AUCTION_OUTBID_MAIL_SUBJECT" }) do
        local s = _G[name]
        if type(s) == "string" and not Secret(s) then out[kind] = ns.GamePattern(s) end
    end
    return out
end

-- What kind a letter is, and the item its subject names. letter = { subject, sender, money, cod, isGM, canReply }.
function ns.MailKind(letter, patterns)
    if type(letter) ~= "table" then return "other" end
    local subject = letter.subject
    if type(subject) == "string" and not Secret(subject) then
        for _, kind in ipairs({ "sold", "expired", "cancelled", "won", "outbid" }) do
            local p = type(patterns) == "table" and patterns[kind]
            if p then
                local item = subject:match(p)
                if item then return kind, item end
            end
        end
    end
    if (tonumber(letter.cod) or 0) > 0 then return "cod" end
    if letter.isGM or not letter.canReply or type(letter.sender) ~= "string" or Secret(letter.sender) then return "other" end
    return "player"
end

-- The inbox sorted: { groups = { [kind] = { letters } }, money (gold waiting), cod (asked for), soon (letters with
-- fewer than SOON_DAYS days left), take (letters Open All would take from: money or items, no COD) }.
-- Each kept letter gets .kind and .item (the subject's item name).
function ns.MailSummary(letters, patterns)
    local s = { groups = {}, money = 0, cod = 0, soon = 0, take = 0 }
    for _, l in ipairs(type(letters) == "table" and letters or {}) do
        if type(l) == "table" then
        local kind, item = ns.MailKind(l, patterns)
        l.kind, l.item = kind, item
        local g = s.groups[kind]
        if not g then g = {}; s.groups[kind] = g end
        g[#g + 1] = l
        local money, cod = tonumber(l.money) or 0, tonumber(l.cod) or 0
        s.money = s.money + money
        s.cod = s.cod + cod
        if cod == 0 and (money > 0 or l.hasItem) then s.take = s.take + 1 end
        if type(l.daysLeft) == "number" and not Secret(l.daysLeft) and l.daysLeft < SOON_DAYS then s.soon = s.soon + 1 end
        end
    end
    for _, g in pairs(s.groups) do
        table.sort(g, function(a, b)
            local x, y = tonumber(a.money) or 0, tonumber(b.money) or 0
            if x ~= y then return x > y end
            return (tonumber(a.daysLeft) or 99) < (tonumber(b.daysLeft) or 99)
        end)
    end
    return s
end

local function DaysText(d)
    d = tonumber(d) or 0
    if d < 1 then return ns:Tr("less than a day") end
    return format(ns:Tr(floor(d) == 1 and "%d day" or "%d days"), floor(d))
end
local function Sum(g, f)
    local n = 0
    for _, l in ipairs(g) do n = n + (tonumber(l[f]) or 0) end
    return n
end

-- The panel's lines: { text, tip = { lines }, tone = "dim"|"bad"|nil }. why(letter) gives an expired auction's reason.
function ns.MailLines(s, why, maxExpired)
    local lines = {}
    if type(s) ~= "table" then return lines end
    local total = 0
    for _, g in pairs(s.groups) do total = total + #g end
    if total == 0 then lines[1] = { text = ns:Tr("Your mailbox is empty."), tone = "dim" }; return lines end
    lines[#lines + 1] = { text = format(ns:TrN(total, "%d letter, %s waiting", "%d letters, %s waiting"), total, ns:Coins(s.money)) }
    if s.soon > 0 then
        lines[#lines + 1] = { text = format(ns:TrN(s.soon, "%d leaves in under %d days: take it first.", "%d leave in under %d days: take them first."), s.soon, SOON_DAYS), tone = "bad" }
    end
    for _, kind in ipairs(ns.MAIL_SORT) do
        local g = s.groups[kind]
        if g and #g > 0 then
            local name = ns:Tr(ns.MAIL_KIND_NAMES[kind])
            if kind == "expired" then
                for i, l in ipairs(g) do
                    if i > (maxExpired or 6) then
                        lines[#lines + 1] = { text = format(ns:Tr("%s: %d more"), name, #g - i + 1), tone = "dim" }
                        break
                    end
                    local count = (tonumber(l.count) or 1) > 1 and (" x" .. l.count) or ""
                    local reason = why and why(l) or nil
                    lines[#lines + 1] = { text = name .. ": " .. tostring(l.item or "?") .. count, tip = { reason, format(ns:Tr("Leaves in %s."), DaysText(l.daysLeft)) } }
                    if reason then lines[#lines + 1] = { text = "    " .. reason, tone = "dim" } end
                end
            elseif kind == "player" or kind == "cod" then
                for i, l in ipairs(g) do
                    if i > 4 then lines[#lines + 1] = { text = format(ns:Tr("%s: %d more"), name, #g - i + 1), tone = "dim" }; break end
                    local what = {}
                    if (tonumber(l.money) or 0) > 0 then what[#what + 1] = ns:Coins(l.money) end
                    if l.hasItem then what[#what + 1] = ns:Tr("items") end
                    local text = name .. ": " .. tostring(l.sender) .. (#what > 0 and ("  " .. table.concat(what, ", ")) or "")
                    if kind == "cod" then text = text .. "  " .. format(ns:Tr("asks %s"), ns:Coins(l.cod)) end
                    lines[#lines + 1] = { text = text, tone = kind == "cod" and "bad" or nil, tip = { tostring(l.subject or ""), format(ns:Tr("Leaves in %s."), DaysText(l.daysLeft)) } }
                end
            else
                local tip = {}
                for i, l in ipairs(g) do
                    if i > 12 then tip[#tip + 1] = "..."; break end
                    tip[#tip + 1] = tostring(l.item or l.subject or "?") .. (((tonumber(l.money) or 0) > 0) and ("  " .. ns:Coins(l.money)) or "")
                end
                local money = Sum(g, "money")
                lines[#lines + 1] = { text = format("%s: %d", name, #g) .. (money > 0 and ("  " .. ns:Coins(money)) or ""), tip = tip }
            end
        end
    end
    return lines
end

------------------------------------------------------------------------------------------
-- The panel (with "Mailbox helpers")
------------------------------------------------------------------------------------------
local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or math.abs(v) == math.huge then return nil end
    return v
end
local function Str(v) if type(v) == "string" and not Secret(v) then return v end end

-- The inbox as plain letters (hidden values left out).
function ns.MailRead()
    local out = {}
    if type(GetInboxNumItems) ~= "function" or type(GetInboxHeaderInfo) ~= "function" then return out end
    local ok, n = pcall(GetInboxNumItems)
    n = ok and Num(n) or 0
    for i = 1, min(n, MAX_LETTERS) do
        local okH, _, _, sender, subject, money, cod, daysLeft, hasItem, _, _, _, canReply, isGM = pcall(GetInboxHeaderInfo, i)
        if okH then
            local l = { index = i, sender = Str(sender), subject = Str(subject), money = Num(money) or 0, cod = Num(cod) or 0,
                daysLeft = Num(daysLeft), hasItem = (not Secret(hasItem)) and hasItem and true or false,
                canReply = (not Secret(canReply)) and canReply and true or false, isGM = (not Secret(isGM)) and isGM and true or false }
            if l.hasItem and type(GetInboxItem) == "function" then
                local okI, _, itemID, _, count = pcall(GetInboxItem, i, 1)
                if okI then l.itemID, l.count = Num(itemID), Num(count) end
            end
            out[#out + 1] = l
        end
    end
    return out
end

-- Why an expired letter's item did not sell (AuctionPost.lua's reason), from what was posted and the prices.
local function Why(l)
    local id = l.itemID
    if not id then return nil end
    local posts = ns.GoldPosts and ns.GoldPosts(false)
    local vendor = Num((select(11, ns:GetItemInfo(id)))) or 0
    return ns.GoldExpiredWhy(posts and posts[id], ns.PriceEntry(id), ns.Today(), vendor)
end
ns.MailExpiredWhy = Why

ns:NewModule("mailTools", function()
    local mail = _G.MailFrame
    if type(mail) ~= "table" then return end
    local panel, rows, glow
    local function Build()
        if panel then return end
        panel = CreateFrame("Frame", "FantasyGlassUIMailSummary", UIParent, ns.template)
        if ns.SetLook then ns:SetLook(panel, "settings") end                               -- (14.5 polish: dressed as the gold panels beside the game's windows)
        panel:SetFrameStrata("HIGH")
        panel:SetBackdrop(ns.BACKDROP)
        ns:Paint(panel, "SetBackdropColor", "window", 0.95)
        ns:Paint(panel, "SetBackdropBorderColor", "@rim", 1)
        if ns.ToolWindowDress then ns.ToolWindowDress(panel) end
        if ns.After then ns:After(0, function() if ns.StarcutWindow then pcall(ns.StarcutWindow, panel) end end) end
        panel:SetPoint("TOPLEFT", mail, "TOPRIGHT", 4, -24)
        panel:SetWidth(270)
        panel:EnableMouse(true)
        panel.title = ns:NewText(panel, 12, "LEFT", true)
        panel.title:SetPoint("TOPLEFT", 10, -8)
        panel.title:SetPoint("RIGHT", panel, "RIGHT", -10, 0)        -- (14.5 polish: wraps at larger text, never past the edge)
        panel.title:SetWordWrap(true)
        panel.title:SetText(ns:Tr("In your mailbox"))
        ns:Paint(panel.title, "SetTextColor", "@accent")
        panel.foot = ns:NewText(panel, 10, "LEFT")
        panel.foot:SetWidth(250)
        panel.foot:SetWordWrap(true)
        ns:Paint(panel.foot, "SetTextColor", "faint")
        panel:Hide()
        rows = {}
        -- a ring round the game's own Open All button (ours, only anchored to it)
        local all = _G.OpenAllMail
        if type(all) == "table" and all.GetObjectType then
            glow = CreateFrame("Frame", nil, panel)
            glow:SetFrameStrata("HIGH")
            glow:SetPoint("TOPLEFT", all, "TOPLEFT", -3, 3)
            glow:SetPoint("BOTTOMRIGHT", all, "BOTTOMRIGHT", 3, -3)
            for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT", 0, 2 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 0, 2 }, { "TOPLEFT", "BOTTOMLEFT", 2, 0 }, { "TOPRIGHT", "BOTTOMRIGHT", 2, 0 } }) do
                local t = glow:CreateTexture(nil, "OVERLAY")
                t:SetColorTexture(1, 1, 1, 1)
                ns:Paint(t, "SetVertexColor", "@accent", 0.9)
                t:SetPoint(side[1]); t:SetPoint(side[2])
                if side[3] > 0 then t:SetWidth(side[3]) else t:SetHeight(side[4]) end
            end
            local ag = glow:CreateAnimationGroup()
            local a = ag:CreateAnimation("Alpha")
            a:SetFromAlpha(1); a:SetToAlpha(0.35); a:SetDuration(0.9)
            ag:SetLooping("BOUNCE")
            glow.ag = ag
            glow:Hide()
        end
    end
    local function Row(i)
        local r = rows[i]
        if not r then
            r = CreateFrame("Frame", nil, panel)
            r:SetSize(250, 16)
            r.text = ns:NewText(r, 11, "LEFT")
            r.text:SetPoint("LEFT", 0, 0)
            r.text:SetWidth(250)
            r.text:SetWordWrap(true)
            r.hl = r:CreateTexture(nil, "BACKGROUND")                 -- (14.5 polish: a row with more to say lights up, as list rows do)
            r.hl:SetAllPoints()
            r.hl:SetTexture(ns.FLAT)
            r.hl:SetVertexColor(1, 1, 1, 0.08)
            r.hl:Hide()
            r:EnableMouse(true)
            r:SetScript("OnEnter", function(self)
                if type(self.suiTip) ~= "table" or #self.suiTip == 0 or not GameTooltip then return end
                self.hl:Show()
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                for _, t in ipairs(self.suiTip) do GameTooltip:AddLine(t, 1, 1, 1, true) end
                GameTooltip:Show()
            end)
            r:SetScript("OnLeave", function(self) self.hl:Hide(); if GameTooltip then GameTooltip:Hide() end end)
            rows[i] = r
        end
        return r
    end
    local drawn
    local function Draw()
        if InCombatLockdown() then return end
        local inbox = _G.InboxFrame
        local open = ns:Usable(mail) and ns.Yes(mail:IsShown()) and (type(inbox) ~= "table" or not inbox.IsShown or (ns:Usable(inbox) and ns.Yes(inbox:IsShown())))
        if not open then
            if panel then panel:Hide() end
            if glow then glow.ag:Stop(); glow:Hide() end
            return
        end
        Build()
        local s = ns.MailSummary(ns.MailRead(), ns.MailPatterns())
        local letters = 0
        for _, g in pairs(type(s) == "table" and type(s.groups) == "table" and s.groups or {}) do letters = letters + #g end
        if letters == 0 and type(s) == "table" and type(s.groups) == "table" then   -- (14.5: an empty mailbox needs no panel)
            panel:Hide(); if glow then glow.ag:Stop(); glow:Hide() end; drawn = {}; return
        end
        local lines = ns.MailLines(s, Why, 6)
        local texts = {}
        -- (14.5 polish) rows and the title sized for the text scale (Larger text up to 175%)
        local rh = math.max(16, math.ceil(11 * (tonumber(ns.fontScale) or 1)) + 5)
        local th = Num(panel.title:GetStringHeight()) or 14
        local top = 8 + math.max(14, th) + 6
        local y = top
        for i, l in ipairs(lines) do
            if i > 22 then break end
            local r = Row(i)
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 10, -y)
            r.text:SetText(l.tone == "bad" and (ns:SignalHex("bad") .. l.text .. "|r") or l.text)
            ns:Paint(r.text, "SetTextColor", l.tone == "dim" and "dim" or "text")
            r.suiTip = l.tip
            local h = math.max(rh, (Num(r.text:GetStringHeight()) or rh) + 4)
            r:SetHeight(h)
            y = y + h
            r:Show()
            texts[i] = l.text
        end
        for i = #texts + 1, #rows do rows[i]:Hide() end
        local take = s.take > 0
        panel.foot:SetText(take and ns:Tr("Take it all with the game's Open All button (ringed). Cash on delivery is left for you to pay.")
            or ns:Tr("Nothing to take."))
        panel.foot:ClearAllPoints()
        panel.foot:SetPoint("TOPLEFT", 10, -y - 4)
        local fh = Num(panel.foot:GetStringHeight()) or 14
        panel:SetHeight(y + 16 + fh)
        panel:Show()
        if glow then
            glow:SetShown(take)
            if take and ns:Motion() then glow.ag:Play() else glow.ag:Stop() end
        end
        drawn = texts
    end
    ns.mailSummaryTest = { Draw = function() Draw(); return drawn end }
    local due = false
    local GuardedDraw = ns:Guard("Mail summary", Draw)
    local function Soon()
        if due then return end
        due = true
        ns:After(0.2, function() due = false; GuardedDraw() end)
    end
    -- Poll inbox/write-page transitions only while mail is open. Retain a
    -- polling fallback on clients that reject lifecycle events.
    local wasInbox, cancelPoll, polling
    local function Poll()
        if InCombatLockdown() or not ns:Usable(mail) or not ns.Yes(mail:IsShown()) then wasInbox = nil; return end
        local inbox = _G.InboxFrame
        local now = type(inbox) ~= "table" or not inbox.IsShown or (ns:Usable(inbox) and ns.Yes(inbox:IsShown()))
        if now ~= wasInbox then wasInbox = now; Soon() end
    end
    local function StartPoll()
        if polling then return end
        cancelPoll = ns:Every(0.3, "Mail summary", Poll)
        polling = true
    end
    local function StopPoll()
        wasInbox = nil
        if type(cancelPoll) == "function" then cancelPoll(); cancelPoll, polling = nil, nil end
    end
    local ev = CreateFrame("Frame")
    local lifecycle = true
    for _, e in ipairs({ "MAIL_SHOW", "MAIL_INBOX_UPDATE", "MAIL_CLOSED", "PLAYER_REGEN_ENABLED" }) do
        local ok, accepted = pcall(ev.RegisterEvent, ev, e)
        if (e == "MAIL_SHOW" or e == "MAIL_CLOSED") and (not ok or accepted == false) then lifecycle = false end
    end
    ev:SetScript("OnEvent", ns:Guard("Mail summary", function(_, event)
        if event == "MAIL_CLOSED" then
            if lifecycle then StopPoll() end
            if panel then panel:Hide() end
            if glow then glow.ag:Stop(); glow:Hide() end
        elseif event == "MAIL_SHOW" or (ns:Usable(mail) and ns.Yes(mail:IsShown())) then
            StartPoll(); Soon()
        end
    end))
    if not lifecycle or (ns:Usable(mail) and ns.Yes(mail:IsShown())) then StartPoll() end
    if ns.TrackStartupResource then ns:TrackStartupResource(function()
        StopPoll()
        local ok1, result1 = pcall(ev.UnregisterAllEvents, ev)
        local ok2, result2 = pcall(ev.SetScript, ev, "OnEvent", nil)
        return ok1 and result1 ~= false and ok2 and result2 ~= false
    end) end

end)
