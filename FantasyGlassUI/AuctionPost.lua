local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (14.5) Posting helper: beside the auction house's sell page, the price, how many and how long to post the
-- item on it, from this house's prices (what you have seen and what Scan prices read), with a word on the
-- deposit when the listing may well not sell. "Fill in price" puts the price on the sell page; how many and
-- how long you set on the game's own page, and posting is always your click on its Post button.
-- What you post is noted (item, price, hours), so an expired auction in the mail can say why (MailboxSorted.lua).
------------------------------------------------------------------------------------------
local floor, max = math.floor, math.max
ns.POST_HOURS = { [1] = 12, [2] = 24, [3] = 48 }     -- (the game's durations: 1, 2 and 3)
local POSTS_CAP = 400                                -- (posts noted per auction house; the oldest go first)

local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end

-- The plan for an item: o = { entry (Prices.lua), today, vendor (what a vendor pays for one), have (how many you
-- carry), other = { price, source } (Auctionator or TSM, when this house has none), deposit (for the plan's
-- quantity and hours, when the game said) }.
-- Returns { price, basis = "today"|"usual"|"other"|"vendor", usual, usualDays, listed, quantity, keep, duration,
-- hours, notes = { text }, warn = { text } }, or nil and why ("no price").
function ns.GoldPostPlan(o)
    o = type(o) == "table" and o or {}
    local e, today = type(o.entry) == "table" and o.entry or nil, o.today or ns.Today()
    local vendor = Num(o.vendor) or 0
    local have = max(0, floor(Num(o.have) or 0))
    local plan = { notes = {}, warn = {} }
    local usual, usualDays = nil, 0
    if e then usual, usualDays = ns.AuctionUsual(e) end
    plan.usual, plan.usualDays = usual, usualDays or 0
    local low = e and Num(e.price) or nil
    if low and low <= 0 then low = nil end
    local fresh = low and Num(e.day) == today
    local base
    if fresh then base, plan.basis = low, "today"
    elseif usual then base, plan.basis = usual, "usual"
    elseif low then base, plan.basis = low, "usual"
    elseif type(o.other) == "table" and Num(o.other.price) and o.other.price > 0 then base, plan.basis, plan.source = o.other.price, "other", o.other.source
    end
    if not Num(base) or base <= 0 then return nil, "no price" end
    plan.price = max(1, base - 1)
    if vendor > 0 and plan.price <= vendor then plan.price, plan.basis = vendor + 1, "vendor" end
    if not Num(plan.price) or plan.price ~= floor(plan.price) then return nil, "no price" end
    -- a vendor pays about as much (after the house's 5% cut): sell it there and keep the deposit
    if vendor > 0 and plan.price * 0.95 <= vendor * 1.15 then
        plan.warn[#plan.warn + 1] = format(ns:Tr("A vendor pays %s each, about as much: selling it there costs no deposit."), ns:Coins(vendor))
    end
    -- cheap today against the usual price
    if fresh and usual and plan.usualDays >= 3 and low <= usual * 0.7 then
        plan.notes[#plan.notes + 1] = format(ns:Tr("Today's lowest is %d%% under the usual %s: holding back may pay."),
            floor((1 - low / usual) * 100 + 0.5), ns:Coins(usual))
    end
    -- how many: never more than twice what the others list, so the price holds
    local age = e and Num(e.listedDay) and ns.DaysBetween(e.listedDay, today)
    local listed = age and age >= 0 and age <= 3 and Num(e.listed) or nil
    if listed and listed < 0 then listed = nil end
    plan.listed = listed
    plan.quantity, plan.keep = have, 0
    if listed and listed > 0 and have > 2 * listed then
        plan.quantity = max(1, floor(listed))
        plan.keep = have - plan.quantity
        plan.notes[#plan.notes + 1] = format(ns:Tr("Only %d listed by others: posting all %d would flood the market. Post the rest later."), listed, have)
    end
    -- how long: a busy market moves within hours, a thin or old one needs time
    local old = not fresh and (not (e and Num(e.day)) or ns.DaysBetween(e.day, today) > 3 or ns.DaysBetween(e.day, today) < 0)
    if listed and listed >= 20 and fresh then
        plan.duration = 1
        plan.notes[#plan.notes + 1] = ns:Tr("A busy market: post short, and post again if you are undercut.")
    elseif (listed ~= nil and listed <= 3) or old or plan.basis == "other" then
        plan.duration = 3
        plan.notes[#plan.notes + 1] = ns:Tr("Few sellers or an old price: give buyers two days.")
    else
        plan.duration = 2
    end
    -- (15.0) your preset for this item: how many and how long, as you saved them
    local preset = type(o.preset) == "table" and o.preset or nil
    if preset and Num(preset.duration) and ns.POST_HOURS[preset.duration] and Num(preset.qty) and preset.qty >= 1 then
        plan.duration, plan.preset = preset.duration, true
        if have > 0 then plan.quantity = math.min(have, floor(preset.qty)); plan.keep = have - plan.quantity end
        plan.notes[#plan.notes + 1] = format(ns:Tr("Your preset: %d at a time, %d hours."), floor(preset.qty), ns.POST_HOURS[preset.duration])
    end
    plan.hours = ns.POST_HOURS[plan.duration]
    if o.item and e then plan.bid, plan.bidWhy = ns.GoldBidAdvice(e, plan.price, vendor, listed) end     -- (15.5, idea 69)
    if plan.basis == "other" then
        plan.warn[#plan.warn + 1] = format(ns:Tr("The price is %s's: search for it here once to be sure."), tostring(plan.source or "?"))
    elseif old then
        plan.warn[#plan.warn + 1] = ns:Tr("The price is more than three days old: search for it once before posting.")
    end
    -- the deposit, against what the listing brings
    local deposit = Num(o.deposit)
    plan.deposit = deposit
    if deposit and deposit > 0 and plan.quantity > 0 then
        local sale = plan.price * plan.quantity * 0.95
        if deposit >= sale * 0.15 then
            plan.warn[#plan.warn + 1] = format(ns:Tr("The deposit, %s, is %d%% of the sale: if it does not sell, that is lost."),
                ns:Coins(deposit), floor(deposit / sale * 100 + 0.5))
        end
    end
    return plan
end

-- (15.5, idea 69) Bid or buyout only, for an item (not a commodity) from its price history: e = its entry, price =
-- the buyout planned, vendor = what a vendor pays, listed = how many others list. Returns a starting bid (nil:
-- set the bid at the buyout) and why, in words. The lowest day in the history is what a patient buyer pays.
function ns.GoldBidAdvice(e, price, vendor, listed)
    price, vendor = Num(price), Num(vendor) or 0
    if type(e) ~= "table" or type(e.hist) ~= "table" or not price or price <= 1 then return nil, nil end
    local lows = {}
    for _, p in pairs(e.hist) do if Num(p) and p > 0 then lows[#lows + 1] = p end end
    if #lows < 3 then return nil, nil end
    table.sort(lows)
    if Num(listed) and listed >= 10 then
        return nil, ns:Tr("Buyout only: with many listed, a buyer takes the cheapest buyout and bids seldom win.")
    end
    local bid = max(vendor + 1, lows[1])
    if bid >= price * 0.9 then return nil, ns:Tr("Buyout only: its price hardly moves, so a lower bid gives nothing away.") end
    return floor(bid), format(ns:TrN(#lows, "Starting bid at its lowest in %d day: a bidder may still pay more.", "Starting bid at its lowest in %d days: a bidder may still pay more."), #lows)
end

-- Why an auction came back unsold: post = { price, day, hours } (what you posted, when noted), entry and usual
-- from this house's prices, vendor what a vendor pays. One sentence.
function ns.GoldExpiredWhy(post, entry, today, vendor)
    local p = type(post) == "table" and Num(post.price) or nil
    local low = type(entry) == "table" and Num(entry.price) or nil
    local usual = type(entry) == "table" and (ns.AuctionUsual(entry)) or nil
    vendor = Num(vendor) or 0
    if p then
        if low and type(entry.day) == "number" and type(post.day) == "number" and entry.day >= post.day and low < p then
            return format(ns:Tr("Undercut: you asked %s, the lowest is now %s (%d%% less)."), ns:Coins(p), ns:Coins(low), floor((1 - low / p) * 100 + 0.5))
        end
        if usual and p > usual * 1.2 then
            return format(ns:Tr("Priced high: you asked %s, %d%% over the usual %s."), ns:Coins(p), floor((p / usual - 1) * 100 + 0.5), ns:Coins(usual))
        end
        if type(entry) == "table" and entry.listed == 0 then
            return format(ns:Tr("No buyer at %s: nobody else lists it either, so buyers are few. A vendor pays %s."), ns:Coins(p), ns:Coins(vendor))
        end
        return format(ns:Tr("No buyer at %s in %d hours: the lowest seen is %s."), ns:Coins(p), tonumber(post.hours) or 24, low and ns:Coins(low) or ns:Tr("unknown"))
    end
    if low then return format(ns:Tr("Not posted through the posting helper; the lowest seen is %s."), ns:Coins(low)) end
    return ns:Tr("No price seen for it here: search for it once to know why.")
end

-- (15.0) Posting presets (idea 48): how many and how long you post an item, saved from the sell page ("Save as
-- preset" on the posting helper) and used by its plan. Account-wide: ns.root.goldPostPresets = { [itemID] = { qty,
-- duration (the game's 1-3) } }, at most PRESET_CAP. They are shown; the game's page is still set by you.
local PRESET_CAP = 200
function ns.GoldPostPreset(id)
    local t = type(ns.root) == "table" and ns.root.goldPostPresets
    local p = type(t) == "table" and Num(id) and t[id]
    if type(p) ~= "table" or not Num(p.qty) or not Num(p.duration) then return nil end
    return p
end
-- Save (or with qty nil, take off) an item's preset. True when kept.
function ns.GoldPostPresetSave(id, qty, duration)
    if type(ns.root) ~= "table" or not Num(id) then return false end
    local t = ns.root.goldPostPresets
    if qty == nil then
        if type(t) == "table" then t[id] = nil; if next(t) == nil then ns.root.goldPostPresets = nil end end
        return true
    end
    qty, duration = Num(qty), Num(duration)
    if not qty or qty < 1 or qty > 10000 or not duration or not ns.POST_HOURS[duration] then return false end
    if type(t) ~= "table" then t = {}; ns.root.goldPostPresets = t end
    if not t[id] then
        local n = 0
        for _ in pairs(t) do n = n + 1 end
        if n >= PRESET_CAP then return false end
    end
    t[id] = { qty = floor(qty), duration = duration }
    return true
end
function ns:ShowPostPresets()
    local lines = {}
    local t = type(ns.root) == "table" and type(ns.root.goldPostPresets) == "table" and ns.root.goldPostPresets or {}
    for id, p in pairs(t) do
        if Num(id) and type(p) == "table" and Num(p.qty) and ns.POST_HOURS[p.duration] then
            local ok, name, link = pcall(ns.GetItemInfo, ns, id)
            local label = (ok and not Secret(link) and type(link) == "string" and link) or (ok and not Secret(name) and type(name) == "string" and name) or ("item:" .. id)
            lines[#lines + 1] = { left = label, sort = (ok and type(name) == "string" and not Secret(name)) and name:lower() or tostring(id),
                right = format(ns:Tr("%d at a time, %d hours"), p.qty, ns.POST_HOURS[p.duration]), tip = { ns:Tr("Right-click to take it off.") },
                click = function(button) if button == "RightButton" then ns.GoldPostPresetSave(id, nil); ns:ShowPostPresets() end end }
        end
    end
    table.sort(lines, function(a, b) return a.sort < b.sort end)
    if #lines == 0 then lines = { { left = ns:Tr("No presets yet: put an item on the auction house's sell page, set how many and how long, and press Save as preset on the posting helper."), tone = "dim", wrap = true } } end
    return ns:ShowList("PostPresets", "Posting presets", lines, "Used by the posting helper beside the sell page. You still set them on the game's page.", 440, 320)
end

-- What you posted, by item, at this auction house: { [id] = { price, day, hours, qty } }.
function ns.GoldPosts(create)
    local root = ns.root
    local key = ns.PriceHouseKey and ns.PriceHouseKey()
    if type(root) ~= "table" or type(key) ~= "string" then return nil end
    if type(root.goldPosts) ~= "table" then
        if not create then return nil end
        root.goldPosts = {}
    end
    local h = root.goldPosts[key]
    if type(h) ~= "table" then
        if not create then return nil end
        h = {}
        root.goldPosts[key] = h
    end
    return h
end
-- Note a post (the newest for an item wins). Keeps POSTS_CAP items, the oldest go first. True when kept.
function ns.GoldPostNote(posts, id, price, hours, qty, today)
    if type(posts) ~= "table" or not Num(id) or not Num(price) or price <= 0 then return false end
    posts[id] = { price = floor(price), day = today or ns.Today(), hours = Num(hours) or 24, qty = Num(qty) or 1 }
    local n, oldest, oldDay = 0, nil, nil
    for k, p in pairs(posts) do
        n = n + 1
        local d = type(p) == "table" and tonumber(p.day) or 0
        if not oldDay or d < oldDay then oldest, oldDay = k, d end
    end
    if n > POSTS_CAP and oldest then posts[oldest] = nil end
    return true
end

------------------------------------------------------------------------------------------
-- The panel beside the auction house (with "Auction house helper")
------------------------------------------------------------------------------------------
local function Ask(obj, method, ...)
    if type(obj) ~= "table" or type(obj[method]) ~= "function" then return nil end
    local ok, v = pcall(obj[method], obj, ...)
    if not ok or Secret(v) then return nil end
    return v
end
local function ItemID(sf)
    local loc = Ask(sf, "GetItem")
    if type(loc) ~= "table" or not (C_Item and C_Item.GetItemID) then return nil, nil end
    local ok, id = pcall(C_Item.GetItemID, loc)
    if not ok or not Num(id) or id <= 0 or id ~= floor(id) then return nil, nil end
    return id, loc
end
local function Have(id)
    local ok, n = pcall(C_Item.GetItemCount, id, false)
    return (ok and Num(n)) or 0
end
local function Deposit(commodity, id, loc, duration, quantity)
    local A = C_AuctionHouse
    if type(A) ~= "table" or quantity <= 0 then return nil end
    local ok, v
    if commodity and type(A.CalculateCommodityDeposit) == "function" then ok, v = pcall(A.CalculateCommodityDeposit, id, duration, quantity)
    elseif not commodity and type(A.CalculateItemDeposit) == "function" then ok, v = pcall(A.CalculateItemDeposit, loc, duration, quantity) end
    return ok and Num(v) or nil
end
-- The plan for what is on a sell page now: plan, id (or nil, why).
function ns.GoldPostPlanFor(sf, commodity)
    local id, loc = ItemID(sf)
    if not id then return nil, "no item" end
    local vendor = Num((select(11, ns:GetItemInfo(id)))) or 0
    local price, source = nil, nil
    if ns.OtherAddonPrice then price, source = ns.OtherAddonPrice(id); price = Num(price) end
    local o = { entry = ns.PriceEntry(id), today = ns.Today(), vendor = vendor, have = Have(id), other = price and { price = price, source = source } or nil,
        preset = ns.GoldPostPreset(id) }                                                  -- (15.0)
    o.item = not commodity                                                                -- (15.5: an item takes a bid)
    local plan, why = ns.GoldPostPlan(o)
    if not plan then return nil, why, id end
    o.deposit = Deposit(commodity, id, loc, plan.duration, plan.quantity)
    if o.deposit then plan = ns.GoldPostPlan(o) end
    return plan, nil, id
end

ns:NewModule("auctionHelper", function()
    local panel, rows, fill
    local Draw, Place
    local current = { key = nil }                 -- (the sell page and item shown)
    local lastState                               -- (what the sell page held at the last look: noted when the game says a listing was made)
    local function SellPage()
        local ahf = _G.AuctionHouseFrame
        if type(ahf) ~= "table" then return nil end
        for _, key in ipairs({ "CommoditiesSellFrame", "ItemSellFrame" }) do
            local sf = ahf[key]
            if type(sf) == "table" and sf.IsVisible and ns.Yes(Ask(sf, "IsVisible")) then return sf, key == "CommoditiesSellFrame" end
        end
        return nil
    end
    local function Line(i)
        local fs = rows[i]
        if not fs then
            fs = ns:NewText(panel, 11, "LEFT")
            fs:SetWidth(256)
            fs:SetWordWrap(true)
            ns:Paint(fs, "SetTextColor", "text")
            rows[i] = fs
        end
        return fs
    end
    local function Build()
        if panel then return panel end
        local ahf = _G.AuctionHouseFrame
        if type(ahf) ~= "table" then return nil end
        panel = CreateFrame("Frame", "FantasyGlassUIPostHelper", ahf, ns.template)
        if ns.SetLook then ns:SetLook(panel, "settings") end                               -- (14.5 polish: dressed as the gold panel it hangs under)
        panel:SetSize(280, 120)
        panel:SetBackdrop(ns.BACKDROP)
        ns:Paint(panel, "SetBackdropColor", "window", 0.95)
        ns:Paint(panel, "SetBackdropBorderColor", "@rim", 1)
        if ns.ToolWindowDress then ns.ToolWindowDress(panel) end
        if ns.After then ns:After(0, function() if ns.StarcutWindow then pcall(ns.StarcutWindow, panel) end end) end
        panel:EnableMouse(true)
        panel.title = ns:NewText(panel, 13, "LEFT", true)
        panel.title:SetPoint("TOPLEFT", 12, -10)
        panel.title:SetPoint("RIGHT", panel, "RIGHT", -12, 0)        -- (14.5 polish: wraps at larger text, never past the edge)
        panel.title:SetWordWrap(true)
        panel.title:SetText(ns:Tr("Posting helper"))
        ns:Paint(panel.title, "SetTextColor", "@accent")
        rows = {}
        fill = ns:CreateButton(panel, "Fill in price", 110, 20, function()
            if InCombatLockdown and InCombatLockdown() then return end
            local sf, commodity = SellPage()
            local plan, why, id
            if sf then plan, why, id = ns.GoldPostPlanFor(sf, commodity) end
            local live, liveCommodity = SellPage()
            if not sf or not id or sf ~= live or commodity ~= liveCommodity or ItemID(sf) ~= id then
                current.key, current.plan, current.page, current.id, current.commodity = nil, nil, nil, nil, nil
                panel:Hide()
                return
            end
            local price = plan and Num(plan.price)
            if not price or price <= 0 or price ~= floor(price) or current.page ~= sf or current.id ~= id
                or current.commodity ~= commodity or not current.plan or current.plan.price ~= price then
                -- Never silently fill a new price. Show the refreshed recommendation first.
                current.key, current.plan, current.page, current.id, current.commodity = tostring(id) .. (commodity and "c" or "i"), plan, sf, id, commodity
                Place(); Draw(plan, why, id)
                ns:Print("The posting recommendation changed. Review it before filling the price.")
                return
            end
            if ns.AuctionSetSellPrice and not ns.AuctionSetSellPrice(sf, price) then ns:Print("This auction house's sell page could not be filled in.") end
        end)
        fill:SetPoint("BOTTOMLEFT", 12, 10)
        ns:ButtonTip(fill, "Put the suggested price on the sell page. How many and how long you choose on the game's page, and posting is your click on its Post button.")
        -- (15.0) Save as preset: how many and how long the game's page holds now, for this item from now on
        local save = ns:CreateButton(panel, "Save as preset", 120, 20, function()
            if InCombatLockdown and InCombatLockdown() then return end
            local sf = SellPage()
            local id = sf and ItemID(sf)
            if not id then return end
            local qty, duration = Num(Ask(sf, "GetQuantity")), Num(Ask(sf, "GetDuration"))
            if ns.GoldPostPresetSave(id, qty, duration) then
                ns:Print("Preset saved: %d at a time, %d hours. /fgui postpresets lists them.", floor(qty), ns.POST_HOURS[duration])
                current.key = nil                                   -- (drawn again with it)
            else ns:Print("The sell page's quantity and duration could not be read.") end
        end)
        save:SetPoint("LEFT", fill, "RIGHT", 6, 0)
        ns:ButtonTip(save, "Keep how many and how long the sell page holds now as this item's preset. The posting helper suggests them next time.")
        panel.presetButton = save
        panel:Hide()
        return panel
    end
    Place = function()
        panel:ClearAllPoints()
        local gp = ns.goldPanel
        if type(gp) == "table" and ns.Yes(Ask(gp, "IsShown")) then panel:SetPoint("TOPLEFT", gp, "BOTTOMLEFT", 0, -6)
        else panel:SetPoint("TOPLEFT", _G.AuctionHouseFrame, "TOPRIGHT", 6, 0) end
    end
    Draw = function(plan, why, id)
        local texts = {}
        local name = id and ns:GetItemInfo(id)
        if type(name) == "string" and not Secret(name) then texts[#texts + 1] = name end
        if not plan then
            texts[#texts + 1] = ns:Tr("No price seen for it here: search for it once, or press Scan prices.")
        else
            local basis = plan.basis == "today" and ns:Tr("1c under today's lowest")
                or plan.basis == "vendor" and ns:Tr("just over what a vendor pays")
                or plan.basis == "other" and format(ns:Tr("from %s"), tostring(plan.source))
                or format(ns:TrN(plan.usualDays or 0, "1c under the usual price (%d day)", "1c under the usual price (%d days)"), plan.usualDays or 0)
            texts[#texts + 1] = format(ns:Tr("Price: %s each, %s"), ns:Coins(plan.price), basis)
            if plan.keep > 0 then texts[#texts + 1] = format(ns:Tr("Post: %d now, keep %d"), plan.quantity, plan.keep)
            else texts[#texts + 1] = format(ns:Tr("Post: all %d"), plan.quantity) end
            texts[#texts + 1] = format(ns:Tr("Duration: %d hours"), plan.hours)
            if plan.deposit then texts[#texts + 1] = format(ns:Tr("Deposit: %s"), ns:Coins(plan.deposit)) end
            if plan.bid then texts[#texts + 1] = format(ns:Tr("Starting bid: %s"), ns:Coins(plan.bid)) end     -- (15.5, idea 69)
            if plan.bidWhy then texts[#texts + 1] = ns:ToneHex("dim", panel) .. plan.bidWhy .. "|r" end
            for _, t in ipairs(plan.notes) do texts[#texts + 1] = ns:ToneHex("dim", panel) .. t .. "|r" end     -- (14.5 polish: the theme's dim, readable on light themes)
            for _, t in ipairs(plan.warn) do texts[#texts + 1] = ns:SignalHex("bad") .. t .. "|r" end
        end
        local y = -(10 + max(14, Num(Ask(panel.title, "GetStringHeight")) or 14) + 9)   -- (14.5 polish: under the title at any text size)
        for i, t in ipairs(texts) do
            local fs = Line(i)
            fs:ClearAllPoints()
            fs:SetPoint("TOPLEFT", 12, y)
            fs:SetText(t)
            fs:Show()
            local h = Num(Ask(fs, "GetStringHeight")) or 14
            y = y - max(14, h) - 3
        end
        for i = #texts + 1, #rows do rows[i]:Hide() end
        fill:SetShown(plan ~= nil)
        if panel.presetButton then panel.presetButton:SetShown(plan ~= nil) end   -- (15.0)
        panel:SetHeight(-y + (plan and 38 or 10))
        current.drawn = texts
    end
    ns.postHelperTest = { Draw = function(plan, why, id) if not Build() then return nil end; current.plan = plan; Draw(plan, why, id); return current.drawn end }
    local acc, since = 0, 0
    local function Look(_, elapsed)
        if InCombatLockdown and InCombatLockdown() then return end
        acc = acc + (tonumber(elapsed) or 0)
        if acc < 0.25 then return end
        since = since + acc
        acc = 0
        if since >= 5 then since, current.key = 0, nil end          -- (a scan or a search may have brought new prices)
        local sf, commodity = SellPage()
        local id = sf and ItemID(sf)
        if not id then
            if panel and panel:IsShown() then panel:Hide() end   -- (the panel is made the first time it is needed)
            current.key, current.plan, current.page, current.id, current.commodity, lastState = nil, nil, nil, nil, nil, nil
            return
        end
        -- what the page holds now, for the note when the listing is made
        local input = sf.PriceInput or sf.UnitPriceInput
        lastState = { id = id, price = Num(Ask(input, "GetAmount")), duration = Num(Ask(sf, "GetDuration")),
            qty = Num(Ask(sf, "GetQuantity")), at = GetTime() }
        if not panel and not Build() then return end
        local key = tostring(id) .. (commodity and "c" or "i")
        if key == current.key and current.page == sf and panel:IsShown() then return end
        current.key = key
        local plan, why = ns.GoldPostPlanFor(sf, commodity)
        current.plan, current.page, current.id, current.commodity = plan, sf, id, commodity
        Place()
        panel:Show()
        Draw(plan, why, id)
    end
    local driver = CreateFrame("Frame")
    driver:Hide()
    driver:SetScript("OnUpdate", ns:Guard("Posting helper", Look))
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "AUCTION_HOUSE_AUCTION_CREATED" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Posting helper", function(_, event)
        if event == "AUCTION_HOUSE_SHOW" then
            current.key, current.plan, current.page, current.id, current.commodity, lastState = nil, nil, nil, nil, nil, nil
            acc, since = 0, 0
            driver:Show()
        elseif event == "AUCTION_HOUSE_CLOSED" then
            driver:Hide()
            if panel then panel:Hide() end
            current.key, current.plan, current.page, current.id, current.commodity, lastState = nil, nil, nil, nil, nil, nil
        elseif event == "AUCTION_HOUSE_AUCTION_CREATED" then
            local s = lastState
            if s and s.price and GetTime() - (s.at or 0) < 5 then
                ns.GoldPostNote(ns.GoldPosts(true), s.id, s.price, ns.POST_HOURS[s.duration or 0] or 24, s.qty, ns.Today())
                if ns.GoldPostLogNote then ns.GoldPostLogNote(ns.GoldPostLog(true), s.id, time(), s.qty, s.price, ns.POST_HOURS[s.duration or 0]) end   -- (15.5, idea 67)
            end
            current.key = nil                                       -- (the page is cleared: look again)
        end
    end))
end)
