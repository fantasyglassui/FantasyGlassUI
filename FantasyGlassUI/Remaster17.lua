local _, ns = ...
------------------------------------------------------------------------------------------
-- (17.0) The remaster. What the redrawn designs wear that 16.x did not:
--   portrait bezels: the design's own ornate frame round the portrait, in four shapes (portraitShape17),
--     on the player, target and focus frames (portraitBezel17 turns them off). The art comes from the
--     Remastered build; the masks, one per shape, are its openings (tools/art17/make_art17.py).
--   the minimap's slim ring: a thin ring in the accent with tick marks and an N at the top, in place of a
--     compass face, so the whole map shows (minimapRing17).
-- Only our own textures are made, sized, shown and hidden here; nothing in a fight (the callers wait).
------------------------------------------------------------------------------------------
local type, ipairs, pcall = type, ipairs, pcall

local BEZEL = ns.MEDIA .. "starcut\\bezel\\"
-- the designs the Remastered build drew bezels for (their folders)
local BEZEL_DESIGNS = { astral = true, aurora = true, dragonfire = true, eclipse = true, emerald_grove = true,
                        glacier = true, obsidian = true, royal_sovereign = true, sapphire = true }
ns.PORTRAIT_SHAPES17 = { "DIAMOND", "ROUNDED", "CLIPPED", "SQUARE" }
local SHAPE = { DIAMOND = "diamond", ROUNDED = "rounded", CLIPPED = "clipped", SQUARE = "square" }
-- each bezel is 128 across; its opening is 98 across for the diamond and 108 for the others
local OPENING = { diamond = 98, rounded = 108, clipped = 108, square = 108 }

local function Shape(v) return SHAPE[v] or "diamond" end

local function Folder(key)
    local meta = ns.SignatureTheme and ns.SignatureTheme(key) or nil
    if not meta then return nil end
    if type(meta.parts) == "table" then meta = ns.SignatureTheme(meta.parts.rims) or nil end   -- (a mixed design: its rims')
    local folder = meta and ns.SignatureFolder and ns.SignatureFolder(meta)
    return (type(folder) == "string" and BEZEL_DESIGNS[folder]) and folder or nil
end

-- The bezel of theme `key` in `shape`, or nil when the theme has none.
function ns.BezelArt17(key, shape)
    if type(key) ~= "string" then return nil end
    local folder = Folder(key)
    return folder and (BEZEL .. folder .. "_" .. Shape(shape)) or nil
end

-- For a portrait S across: the bezel's size, its mask (under starcut\), and the 3D model's inset
-- (the model can't be cut to shape, so it sits in the largest square inside the opening).
function ns.BezelGeometry17(shape, S)
    local s = Shape(shape)
    local size = S * 128 / OPENING[s]
    local inset = (s == "diamond") and (S / 4 + 1) or 3
    return size, "bezel\\mask_" .. s, inset
end

-- The bezel frame `f` wears now, or nil.
function ns.BezelFor17(f)
    local db = ns.db
    if type(db) ~= "table" or db.portraitBezel17 == false then return nil end
    if ns.StarcutKind and ns.StarcutKind(f) == "party" then return nil end
    if ns.StarcutFrames and not ns.StarcutFrames(f) then return nil end
    return ns.BezelArt17(db.theme, db.portraitShape17)
end

function ns.MapRingArt17() return ns.MEDIA .. "starcut\\map_ring17" end
function ns.MapRingOn17()
    local db = ns.db
    return type(db) == "table" and db.minimapRing17 ~= false
end

-- The slim ring on a round minimap. It stands in for the round map's ring (its alpha goes to nothing, so the
-- code that shows it keeps working); on a square, diamond or cut map it hides. Our own frame on the map:
-- sizing it is allowed in a fight, but it is only ever called from the map's shape code, out of one.
local ring
function ns:ApplyMinimapRing17()
    if type(Minimap) ~= "table" or not CreateFrame then return false end
    local on = ns.MapRingOn17() and ns.minimapShape == "ROUND"
    local old = ns.MinimapRings16 and ns.MinimapRings16()
    if type(old) == "table" and old.SetAlpha then old:SetAlpha(on and 0 or 1) end
    -- the zone's name sits at the top of the map's panel, where the ring's N is: with the ring it goes under the
    -- map, and the panel grows by a line so the coordinates and clock stay clear of it
    local box = ns.minimapBox
    local zone = type(box) == "table" and rawget(box, "suiZone")
    if zone then
        if on and not box.sui17Moved then
            box.sui17Height = box:GetHeight()
            box.sui17Moved = true
        elseif not on and box.sui17Moved then
            box.sui17Moved = nil
            zone:ClearAllPoints(); zone:SetPoint("TOP", box, "TOP", 0, -6)
            if box.sui17Height then box:SetHeight(box.sui17Height) end
        end
    end
    if not on then
        if ring then ring:Hide() end
        return false
    end
    if not ring then
        ring = CreateFrame("Frame", nil, Minimap)
        ring:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 4)
        local t = ring:CreateTexture(nil, "OVERLAY")
        t:SetTexture(ns.MapRingArt17())
        t:SetAllPoints(ring)
        if ns.Paint then ns:Paint(t, "SetVertexColor", "@accent", 1) end
        ring.tex = t
        local function Fit()
            -- the ring's band is 86.5 of the picture's 115 half-width, just outside the map's edge (83 of 115)
            local w = ns.SafeWidth and ns.SafeWidth(Minimap) or 0
            w = (type(w) == "number" and w > 0) and w or 140
            local half = w / 2 * 115 / 83
            ring:ClearAllPoints()
            ring:SetPoint("CENTER", Minimap, "CENTER", 0, 0)
            ring:SetSize(half * 2, half * 2)
        end
        ring.Fit = Fit
        if ns.HookScriptOn then ns:HookScriptOn("minimap", Minimap, "OnSizeChanged", Fit) end
    end
    ring.Fit()
    ring:Show()
    if zone and box.sui17Moved then
        zone:ClearAllPoints()
        zone:SetPoint("TOP", Minimap, "BOTTOM", 0, -((ring:GetHeight() - (ns.SafeWidth and ns.SafeWidth(Minimap) or 140)) / 2) + 2)
        if box.sui17Height then box:SetHeight(box.sui17Height + 16) end
    end
    return true
end

-- The design's divider over the main action bar (barDivider17): the redrawn designs' own ornament, or the
-- add-on's plain divider in the accent on any other theme. Our own frame on the bar, so it shows and hides
-- with it; made and placed out of a fight only.
function ns.BarDividerArt17(key)
    local folder = Folder(key)
    if folder then return ns.MEDIA .. "starcut\\signature\\" .. folder .. "\\divider.tga", true end
    return ns.MEDIA .. "divider.tga", false
end
local divider
local function MainBar()
    local list = {}
    if ns.db and ns.db.barEngine and type(_G.FantasyGlassUIBar1) == "table" then
        for k = 1, 3 do
            local name = "FantasyGlassUIBar" .. k
            list[#list + 1] = { _G[name], _G[name .. "Button1"], _G[name .. "Button12"] }
        end
    else
        -- (the game's bottom bars, as ActionBars.lua finds them; nil where a client names them otherwise)
        for _, d in ipairs({ { "MainActionBar", "ActionButton" }, { "MultiBarBottomLeft", "MultiBarBottomLeftButton" }, { "MultiBarBottomRight", "MultiBarBottomRightButton" } }) do
            list[#list + 1] = { _G[d[1]], _G[d[2] .. 1], _G[d[2] .. 12] }
        end
    end
    local main = list[1]
    if not (type(main[1]) == "table" and type(main[2]) == "table" and type(main[3]) == "table") then return nil end
    local bars = { { main[1], main[2], main[3] } }
    for i = 2, #list do
        local b = list[i]
        if type(b[1]) == "table" and type(b[2]) == "table" and type(b[3]) == "table" then bars[#bars + 1] = { b[1], b[2], b[3] } end
    end
    local top = ns.BarDividerTop17(bars)
    return top[1], top[2], top[3]
end
-- The bars stacked on the main one (Bar 2 and Bar 3, or the game's bottom bars), lowest first: the divider goes
-- over the top one that shows. `bars` is { { frame, first, last }, ... } with the main bar first.
function ns.BarDividerTop17(bars)
    local top = bars[1]
    local function Num(v) return (type(v) == "number" and not (ns.IsSecret and ns:IsSecret(v))) and v or nil end
    local moved = true
    while moved do
        moved = false
        local t = Num(top[2]:GetTop())
        for i = 2, #bars do
            local b = bars[i]
            local f = b[2]
            if b ~= top and f and f:IsVisible() then
                local bottom, fl, tl, tr, fr = Num(f:GetBottom()), Num(f:GetLeft()), Num(top[2]:GetLeft()), Num(top[3]:GetRight()), Num(b[3]:GetRight())
                if t and bottom and fl and tl and tr and fr and bottom >= t - 4 and bottom <= t + 24 and fl < tr and fr > tl then
                    top, moved = b, true
                    break
                end
            end
        end
    end
    return top
end
function ns:ApplyBarDivider17()
    if InCombatLockdown and InCombatLockdown() then return false end
    local on = type(ns.db) == "table" and ns.db.barDivider17 ~= false and ns.db.actionBars ~= false
    local bar, first, last = MainBar()
    if not (on and type(bar) == "table" and type(first) == "table" and type(last) == "table") then
        if divider then divider:Hide() end
        return false
    end
    if not divider then
        divider = CreateFrame("Frame", nil, UIParent)
        divider:EnableMouse(false)
        divider.tex = divider:CreateTexture(nil, "ARTWORK")
        divider.tex:SetAllPoints()
    end
    if divider:GetParent() ~= bar then divider:SetParent(bar) end
    divider:SetFrameLevel((bar:GetFrameLevel() or 1) + 2)
    local art, own = ns.BarDividerArt17(ns.db.theme)
    divider.tex:SetTexture(art)
    if own then divider.tex:SetVertexColor(1, 1, 1, 1)
    elseif ns.Paint then ns:Paint(divider.tex, "SetVertexColor", "@accent", 0.9) end
    divider:ClearAllPoints()
    divider:SetPoint("BOTTOMLEFT", first, "TOPLEFT", -24, 2)
    divider:SetPoint("BOTTOMRIGHT", last, "TOPRIGHT", 24, 2)
    divider:SetHeight(16)
    divider:Show()
    return true
end

-- Drawn at login, after the bars are built, and again when the theme changes (out of a fight).
if CreateFrame then
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_LOGIN")
    ev:SetScript("OnEvent", function()
        if ns.After then ns:After(1, function() pcall(ns.ApplyBarDivider17, ns) end) end
    end)
    if ns.OnTheme then ns:OnTheme(function() if not (InCombatLockdown and InCombatLockdown()) then pcall(ns.ApplyBarDivider17, ns) end end) end
end

-- Glass you can read on (glassPanels17): chat's background and the quest tracker's panel are at least this
-- strong (in percent), so words hold over bright scenery. A strength set higher stays as it is.
function ns.GlassStrength17(base, floor)
    base = tonumber(base) or 0
    if type(ns.db) ~= "table" or ns.db.glassPanels17 == false then return base end
    return math.max(base, tonumber(floor) or 0)
end
function ns:ApplyGlass17()
    if ns.SetChatBackground and ns.db then pcall(ns.SetChatBackground, ns, ns.db.chatBg or 25) end
    local body = ns.trackerTest and ns.trackerTest.body
    if body and ns.Paint then ns:Paint(body, "SetBackdropColor", "bg2", ns.GlassStrength17(55, 78) / 100) end
    return true
end

-- The welcome (FantasyGlassUI_Options/Welcome17.lua): once per account, never in safe mode.
function ns.Welcome17Due(root)
    root = root or ns.root
    return type(root) == "table" and not root.welcome17Seen and not root.safeMode
end
-- What the welcome may change, kept when it opens so "Skip: keep everything as it was" can put it back.
local WELCOME_KEEP = { "theme", "accent", "portraitShape17", "minimapRound", "minimapDiamond", "role" }
function ns.Welcome17Snapshot(db)
    local out = {}
    for _, k in ipairs(WELCOME_KEEP) do out[k] = db[k] end
    return out
end
function ns.Welcome17Restore(db, snap)
    local changed = false
    for _, k in ipairs(WELCOME_KEEP) do
        if db[k] ~= snap[k] then db[k] = snap[k]; changed = true end
    end
    return changed
end
