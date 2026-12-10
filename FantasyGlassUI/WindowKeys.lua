local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- Keyboard control of the game's windows (12.2): with an NPC's talk, a quest, a vendor, the
-- mailbox, loot, a trainer, a flight master, a book or a question box open, Tab (or Down) goes to
-- the next thing to press, Shift+Tab (or Up) to the one before, and Enter or Space presses it. A
-- ring shows where you are and, if you like, each one is said aloud. Escape closes the window as
-- always. Only while such a window is open, never while you type, and never in a fight (the game
-- does not let add-ons take keys then).
------------------------------------------------------------------------------------------
ns.WINDOW_KEYS_FRAMES = { "GossipFrame", "QuestFrame", "QuestLogPopupDetailFrame", "MerchantFrame", "MailFrame", "OpenMailFrame",
                          "ItemTextFrame", "LootFrame", "ClassTrainerFrame", "TaxiFrame", "BankFrame", "GuildRegistrarFrame",
                          "TabardFrame", "PetStableFrame" }
-- (not the game menu: logging out and quitting are the game's own to press)
local POPUPS = { "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4" }
local shownAt = setmetatable({}, { __mode = "k" })
local watched = setmetatable({}, { __mode = "k" })
local owned = setmetatable({}, { __mode = "k" })
local order = 0
local function KeysOn(key) if ns.KeysOn then return ns.KeysOn(key) end return ns.db and ns.db[key] end   -- (15.0) screen reader mode turns the keys on
-- Only the original shared list and window constructors opt in. No arbitrary Blizzard frame registration.
function ns.RegisterOwnedKeyWindow(f)
    local R = ns.nextRuntime
    if not R or not R.frameWritable(f) or not f.HookScript or owned[f] then return false end
    local ok, accepted = pcall(f.HookScript, f, "OnShow", function(self)
        order = order + 1; owned[self] = order
        if ns.db and ns.db.screenReader and ns.ScreenReaderOpened then ns:After(0.2, function() pcall(ns.ScreenReaderOpened, self) end) end   -- (15.0) its title and size said
    end)
    if not ok or Secret(accepted) or accepted == false then return false end
    order = order + 1; owned[f] = order
    return true
end

local function Shown(f)
    if Secret(f) or type(f) ~= "table" or not f.IsVisible then return false end
    if f.IsForbidden then
        local ok, forbidden = pcall(f.IsForbidden, f)
        if not ok or Secret(forbidden) or forbidden ~= false then return false end
    end
    local ok, v = pcall(f.IsVisible, f)
    return ok and not Secret(v) and v == true
end
-- The window in front: a question box first, then the one opened last.
function ns.WindowKeysFront()
    for _, name in ipairs(POPUPS) do
        local f = _G[name]
        if Shown(f) then return f end
    end
    local best, at = nil, -1
    for _, name in ipairs(ns.WINDOW_KEYS_FRAMES) do
        local f = _G[name]
        if Shown(f) then
            local t = shownAt[f] or 0
            if t > at then best, at = f, t end
        end
    end
    if best then return best end
    -- The settings window has its own keyboard handler. Avoid two consumers of one key.
    if ns.db and KeysOn("keyNav") and Shown(_G.FantasyGlassUIConfig) then return nil end
    local R = ns.nextRuntime
    if R and not R.inCombat() then
        for f, seq in pairs(owned) do
            if seq > at and R.frameWritable(f) and Shown(f) then best, at = f, seq end
        end
    end
    return best
end

-- What can be pressed in a window, top to bottom and left to right.
local function Locked()
    if ns.nextRuntime then return ns.nextRuntime.inCombat() end
    if type(InCombatLockdown) ~= "function" then return true end
    local ok, v = pcall(InCombatLockdown)
    return not ok or Secret(v) or v ~= false
end
local function Pressable(b, own)
    if Secret(b) or type(b) ~= "table" then return false end
    local R = ns.nextRuntime
    if own and (not R or not R.frameWritable(b) or not b.Click) then return false end
    if b.IsForbidden then local ok, v = pcall(b.IsForbidden, b); if not ok or Secret(v) or v ~= false then return false end end
    if b.suiNavSkip then return false end
    local okT, isButton = pcall(b.IsObjectType, b, "Button")
    if not (okT and not Secret(isButton) and isButton == true) or not Shown(b) then return false end
    if b.IsEnabled then local ok, on = pcall(b.IsEnabled, b); if not ok or Secret(on) or on == false or (own and on ~= true) then return false end end
    if b.IsMouseClickEnabled then local ok, on = pcall(b.IsMouseClickEnabled, b); if not ok or Secret(on) or on == false or (own and on ~= true) then return false end end
    local okW, w = pcall(b.GetWidth, b)
    local okH, h = pcall(b.GetHeight, b)
    local validSize = okW and okH and not Secret(w) and not Secret(h) and type(w) == "number" and type(h) == "number"
        and w == w and h == h and math.abs(w) < math.huge and math.abs(h) < math.huge
    if own and not validSize then return false end
    if validSize and (w < 8 or h < 8) then return false end
    return true
end
function ns.WindowKeysButtons(frame)
    local list, seen, count = {}, {}, 0
    local own = owned[frame] ~= nil
    local function walk(f, depth)
        if depth > 8 or count >= 400 or Secret(f) or type(f) ~= "table" or not f.GetChildren then return end
        if f.IsForbidden then local ok, v = pcall(f.IsForbidden, f); if not ok or Secret(v) or v ~= false then return end end
        local ok, children = pcall(function() return { f:GetChildren() } end)
        if not ok then return end
        for _, child in ipairs(children) do
            if count >= 400 then return end
            count = count + 1
            if not Secret(child) and type(child) == "table" and not seen[child] then
                seen[child] = true
                if Pressable(child, own) then
                    local eligible = true
                    if own and frame.area and child.line then
                        -- Only rows intersecting the scroll viewport are actionable by keyboard.
                        local R = ns.nextRuntime
                        local top, bottom = R.number(R.frameRead(child, "GetTop")), R.number(R.frameRead(child, "GetBottom"))
                        local high, low = R.number(R.frameRead(frame.area, "GetTop")), R.number(R.frameRead(frame.area, "GetBottom"))
                        eligible = top and bottom and high and low and top > low and bottom < high
                    end
                    if eligible then list[#list + 1] = child end
                end
                if Shown(child) and (not own or ns.nextRuntime.frameWritable(child)) then walk(child, depth + 1) end
            end
        end
    end
    walk(frame, 0)
    local function place(b)
        local function coordinate(method)
            local ok, v = pcall(method, b)
            if ok and not Secret(v) and type(v) == "number" and v == v and math.abs(v) < math.huge then return v end
            return 0
        end
        local top, left = coordinate(b.GetTop), coordinate(b.GetLeft)
        return math.floor(top / 6 + 0.5), left                      -- (buttons a few pixels apart count as one row)
    end
    local positions = {}
    for i, b in ipairs(list) do local t, l = place(b); positions[b] = { t, l, i } end
    table.sort(list, function(a, b)
        local x, y = positions[a], positions[b]
        local la, lb = rawget(a, "suiNavLast") == true, rawget(b, "suiNavLast") == true      -- (15.5) a window's Close after its lines
        if la ~= lb then return lb end
        if x[1] ~= y[1] then return x[1] > y[1] end
        if x[2] ~= y[2] then return x[2] < y[2] end
        return x[3] < y[3]
    end)
    return list
end
-- What a button says: its own text, a line of text on it, or the name beside it (a vendor's item).
local function Clean(t)
    if type(t) ~= "string" or Secret(t) then return nil end
    t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|H.-|h(.-)|h", "%1")
    t = t:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    return t ~= "" and t or nil
end
local function TextOf(f)
    if Secret(f) or type(f) ~= "table" then return nil end
    if f.IsForbidden then local ok, blocked = pcall(f.IsForbidden, f); if not ok or Secret(blocked) or blocked ~= false then return nil end end
    if f.GetText then local ok, t = pcall(f.GetText, f); t = ok and Clean(t); if t then return t end end
    for _, key in ipairs({ "Text", "Name", "name", "Label", "label", "Title" }) do
        local fs = rawget(f, key)
        if not Secret(fs) and type(fs) == "table" and fs.GetText then local ok, t = pcall(fs.GetText, fs); t = ok and Clean(t); if t then return t end end
    end
    if f.GetRegions then
        local okRegions, regions = pcall(function() return { f:GetRegions() } end)
        if okRegions then
            for _, r in ipairs(regions) do
                if not Secret(r) and type(r) == "table" and Shown(r) then
                    local okO, isText = pcall(r.IsObjectType, r, "FontString")
                    if okO and not Secret(isText) and isText == true then
                        local ok, t = pcall(r.GetText, r); t = ok and Clean(t); if t then return t end
                    end
                end
            end
        end
    end
    return nil
end
function ns.WindowKeysLabel(b)
    if Secret(b) or type(b) ~= "table" then return nil end
    local t = Clean(rawget(b, "suiNavLabel")) or TextOf(b)
    if t then return t end
    local ok, parent = pcall(b.GetParent, b)
    t = ok and not Secret(parent) and type(parent) == "table" and TextOf(parent)
    if t then return t end
    local name = ns.SafeName(b)                                 -- (14.5)
    if type(name) == "string" and name:find("Close") then return ns:Tr("Close") end
    return ns:Tr("Button")
end

-- Moving and pressing ---------------------------------------------------------------------------
local keys, ring, at, front, focusedLine
local function LineOf(b)
    local line = rawget(b, "line")
    if not Secret(line) then return line end
end
local function Ring()
    if ring then return ring end
    ring = CreateFrame("Frame", nil, UIParent)
    ring:SetFrameStrata("TOOLTIP")
    local W = 3                                                    -- (thick enough to find at a glance)
    for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT", nil, W }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, W },
                            { "TOPLEFT", "BOTTOMLEFT", W, nil }, { "TOPRIGHT", "BOTTOMRIGHT", W, nil } }) do
        local t = ring:CreateTexture(nil, "OVERLAY")
        t:SetTexture(ns.FLAT)
        t:SetPoint(side[1]); t:SetPoint(side[2])
        if side[3] then t:SetWidth(side[3]) else t:SetHeight(side[4]) end
        ns:Paint(t, "SetVertexColor", "@accent", 1)
        t.sui = true
    end
    ring:Hide()
    return ring
end
local function Focus(b, index, total)
    local r = Ring()
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", b, "TOPLEFT", -4, 4)
    r:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 4, -4)
    r:Show()
    ns.windowKeysFocus = b
    focusedLine = owned[front] and LineOf(b) or nil
    if owned[front] and ns.ReadingRuler and rawget(b, "line") ~= nil then pcall(ns.ReadingRuler, front, b) end     -- (15.0, idea 149: the ruler follows the keys)
    local label = ns.WindowKeysLabel(b)
    ns.windowKeysSaid = format(ns:Tr("%s, %d of %d"), label, index, total)
    if ns.db.screenReader and ns.ScreenReaderLine then ns.windowKeysSaid = ns.ScreenReaderLine(label, ns.ScreenReaderState(b), index, total) end   -- (15.0) with how it is set
    if KeysOn("windowKeysSay") then ns:StopReading(); ns:Speak(ns.windowKeysSaid) end
    return label
end
-- Act on one key. Returns true when the key was used (and the game should not have it).
-- (15.0, idea 147) `bound`: from a key binding of its own (one key to move, another to press), which works with
-- the switch off too.
function ns.WindowKeysPress(key, bound)
    if not (ns.db and (KeysOn("windowKeys") or bound)) or Locked() then return false end
    if GetCurrentKeyBoardFocus then
        local ok, focus = pcall(GetCurrentKeyBoardFocus)
        if not ok or Secret(focus) or focus then return false end
    end      -- (you are typing)
    local f = ns.WindowKeysFront()
    if not f then return false end
    if f ~= front then front, at, focusedLine, ns.windowKeysFocus = f, 0, nil, nil; if ring then ring:Hide() end end
    local list = ns.WindowKeysButtons(f)
    if #list == 0 then return false end
    local current = 0
    for i, b in ipairs(list) do if b == ns.windowKeysFocus and (not owned[f] or LineOf(b) == focusedLine) then current = i end end
    at = current
    if current == 0 then ns.windowKeysFocus, focusedLine = nil, nil; if ring then ring:Hide() end end       -- (the list may have changed under it)
    if key == "TAB" or key == "DOWN" or key == "UP" then
        local back = key == "UP" or (key == "TAB" and IsShiftKeyDown())
        local now = (at and at > 0) and at or 0
        if back then at = (now <= 1) and #list or now - 1 else at = now % #list + 1 end
        Focus(list[at], at, #list)
        return true
    elseif key == "ENTER" or key == "SPACE" then
        local b = list[at or 0]
        if not (b and b == ns.windowKeysFocus and Pressable(b, owned[f] ~= nil)) then return false end
        ns.windowKeysPressed = b
        pcall(b.Click, b, "LeftButton")
        if ring then ring:Hide() end
        ns.windowKeysFocus, focusedLine, at = nil, nil, 0
        return true
    end
    return false
end

-- (always ready: the switch is read as it goes, so it works the moment it is switched on)
local start = CreateFrame("Frame")
start:RegisterEvent("PLAYER_LOGIN")
start:SetScript("OnEvent", function()
    keys = CreateFrame("Frame", "FantasyGlassUIWindowKeys", UIParent)
    keys:SetFrameStrata("DIALOG")
    keys:Hide()
    keys:SetScript("OnKeyDown", function(self, key)
        if Locked() then return end                      -- (the game owns the keys in a fight)
        local used = ns.WindowKeysPress(key)
        pcall(self.SetPropagateKeyboardInput, self, not used)
    end)
    local function Watch(f)
        if Locked() or Secret(f) or type(f) ~= "table" or watched[f] or not ns:Usable(f) or not f.HookScript then return end
        local ok, accepted = pcall(f.HookScript, f, "OnShow", function(self) shownAt[self] = GetTime() end)
        if ok and not Secret(accepted) and accepted ~= false then watched[f] = true end
    end
    for _, name in ipairs(ns.WINDOW_KEYS_FRAMES) do Watch(_G[name]) end
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_REGEN_DISABLED")
    ev:SetScript("OnEvent", function() keys:Hide(); if ring then ring:Hide() end end)
    ns:Every(0.25, "Window keys", function()
        for _, name in ipairs(ns.WINDOW_KEYS_FRAMES) do Watch(_G[name]) end
        local want = KeysOn("windowKeys") and not Locked() and ns.WindowKeysFront() ~= nil
        if want and not keys:IsShown() then
            keys:Show()
            keys:EnableKeyboard(true)
            pcall(keys.SetPropagateKeyboardInput, keys, true)
        elseif not want and keys:IsShown() then
            keys:Hide()
            if ring then ring:Hide() end
            ns.windowKeysFocus, front = nil, nil
        end
        if ring and ring:IsShown() and not Shown(ns.windowKeysFocus) then ring:Hide() end
    end)
end)
