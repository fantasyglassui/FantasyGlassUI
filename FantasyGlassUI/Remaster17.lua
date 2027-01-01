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
    if ns.Remastered17 and ns.Remastered17() then return false end   -- (the 17.0 build's own setup greets the player instead)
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

------------------------------------------------------------------------------------------
-- (17.0) The 17.0 layout: every panel where the in-game mockup has it, at the mockup's size on your screen.
-- The mockup is drawn on a screen 1600 by 900; on yours each panel is placed and scaled by your screen's
-- height over 900, so the proportions are the mockup's whether the game's scale is large or pixel-perfect.
-- Each entry: the panel's key, its point, the screen's point, where it sits on the mockup (x, y, in the
-- mockup's pixels from that screen point) and `f`, how much bigger it is there than at its own size
-- (a function when its own size is a setting). Panels that are the game's own (chat) stay where they are.
------------------------------------------------------------------------------------------
local function UfF() return 240 / math.max(1, tonumber(ns.db and ns.db.ufW) or 240) end
ns.LAYOUT17 = {
    { key = "ufPlayer", point = "LEFT", rel = "BOTTOMLEFT", x = 500, y = 234, f = UfF, lift = true },        -- the plate; its bezel hangs to its left
    { key = "ufTarget", point = "RIGHT", rel = "BOTTOMRIGHT", x = -500, y = 234, f = UfF, lift = true },
    { key = "ufPet", point = "LEFT", rel = "BOTTOMLEFT", x = 477, y = 145, f = 120 / 140, lift = true },
    { key = "ufToT", point = "RIGHT", rel = "BOTTOMRIGHT", x = -477, y = 145, f = 1, lift = true },
    { key = "ufFocus", point = "LEFT", rel = "BOTTOMLEFT", x = 300, y = 420, f = 1 },           -- (not on the mockup: between the party and chat)
    { key = "ufParty1", point = "LEFT", rel = "TOPLEFT", x = 75, y = -260, f = 1 },
    { key = "ufParty2", point = "LEFT", rel = "TOPLEFT", x = 75, y = -308, f = 1 },
    { key = "ufParty3", point = "LEFT", rel = "TOPLEFT", x = 75, y = -356, f = 1 },
    { key = "ufParty4", point = "LEFT", rel = "TOPLEFT", x = 75, y = -404, f = 1 },
    { key = "playerCast", point = "BOTTOM", rel = "BOTTOM", x = 0, y = 330, f = 340 / 260, lift = true },
    { key = "fgbar1", point = "BOTTOM", rel = "BOTTOM", x = 0, y = 44, f = 46 / 38 },
    { key = "fgbar2", point = "BOTTOM", rel = "BOTTOM", x = 0, y = 98, f = 46 / 38 },
    { key = "fgbar3", point = "BOTTOM", rel = "BOTTOM", x = 0, y = 98, f = 46 / 38, lift = 2 },   -- (over Bar 2 when that shows)
    { key = "xpBar", point = "BOTTOM", rel = "BOTTOM", x = 0, y = 8, f = 720 / 500 },
    { key = "tracker", point = "TOPRIGHT", rel = "TOPRIGHT", x = -22, y = -320, f = 300 / 266 },
    { key = "minimap", point = "TOPRIGHT", rel = "TOPRIGHT", x = -46, y = -22, f = 166 / 180 },
    { key = "Buffs", point = "TOPRIGHT", rel = "TOPRIGHT", x = -290, y = -18, f = 34 / 30 },
    { key = "Debuffs", point = "TOPRIGHT", rel = "TOPRIGHT", x = -290, y = -84, f = 34 / 30 },
}
ns.LAYOUT17_SCALE_MAX = 3
ns.LAYOUT17_BAR_PADDING = 7                 -- (the bars' gap at 38 across, so that scaled it is the mockup's 8 at 46)

-- The mockup has one action bar. Each of your own Bar 2 and Bar 3 that is on sits in a row over it, and the
-- frames and cast bar above the bars (lift = true) rise by a row each; Bar 3 (lift = 2) rises only over Bar 2.
ns.LAYOUT17_ROW = 54
function ns.Layout17Rows(db)
    db = db or ns.db
    if type(db) ~= "table" or not db.barEngine then return 0, false end
    local bars = type(db.engineBars) == "table" and db.engineBars or {}
    local function on(k) return not (type(bars[k]) == "table" and bars[k].off) end
    local two, three = on(2), on(3)
    return (two and 1 or 0) + (three and 1 or 0), two
end
-- For a screen `height` units tall: entry `e`'s saved spot { point, relPoint, x, y } and its scale. `rows` and
-- `two`: the bars over Bar 1 (Layout17Rows).
function ns.Layout17Place(e, height, rows, two)
    local k = (tonumber(height) or 768) / 900
    local f = type(e.f) == "function" and e.f() or e.f or 1
    local scale = math.max(0.5, math.min(ns.LAYOUT17_SCALE_MAX, k * f))
    local y = e.y
    if e.lift == true then y = y + (rows or 0) * ns.LAYOUT17_ROW
    elseif e.lift == 2 and two then y = y + ns.LAYOUT17_ROW end
    -- (a point's offsets are in the panel's own scaled units: divided by its scale, they land at the mockup's spot)
    return { e.point, e.rel, e.x * k / scale, y * k / scale }, scale
end

local LAYOUT17_KEEP = { "minimapRound", "minimapDiamond", "minimapCut" }
-- Puts the 17.0 layout into `db` for a screen `height` units tall, keeping what it changes in db.layout17Before.
-- Pure on db (the caller moves the panels).
function ns.Layout17Into(db, height)
    if type(db) ~= "table" then return false end
    db.pos = type(db.pos) == "table" and db.pos or {}
    db.scale = type(db.scale) == "table" and db.scale or {}
    local before = { pos = {}, scale = {}, keep = {}, bars = {} }
    local rows, two = ns.Layout17Rows(db)
    for _, e in ipairs(ns.LAYOUT17) do
        local p = db.pos[e.key]
        before.pos[e.key] = type(p) == "table" and { p[1], p[2], p[3], p[4] } or false
        before.scale[e.key] = db.scale[e.key] or false
        local pos, scale = ns.Layout17Place(e, height, rows, two)
        db.pos[e.key], db.scale[e.key] = pos, scale
    end
    for _, k in ipairs(LAYOUT17_KEEP) do before.keep[k] = db[k] == nil and "nil" or db[k] end
    db.minimapRound, db.minimapDiamond, db.minimapCut = true, false, "NONE"
    db.engineBars = type(db.engineBars) == "table" and db.engineBars or {}
    for k = 1, 3 do
        local saved = type(db.engineBars[k]) == "table" and db.engineBars[k] or {}
        before.bars[k] = { padding = saved.padding == nil and "nil" or saved.padding, size = saved.size == nil and "nil" or saved.size }
        saved.padding, saved.size = ns.LAYOUT17_BAR_PADDING, 38
        db.engineBars[k] = saved
    end
    db.layout17Before, db.layout17 = before, true
    return true
end
-- Back to how it was before the 17.0 layout. Pure on db.
function ns.Layout17Back(db)
    local b = type(db) == "table" and db.layout17Before
    if type(b) ~= "table" then return false end
    for key, p in pairs(b.pos or {}) do db.pos[key] = p or nil end
    for key, s in pairs(b.scale or {}) do db.scale[key] = s or nil end
    for k, v in pairs(b.keep or {}) do if v == "nil" then db[k] = nil else db[k] = v end end
    for k, v in pairs(b.bars or {}) do
        local saved = type(db.engineBars) == "table" and db.engineBars[k]
        if type(saved) == "table" then
            if v.padding == "nil" then saved.padding = nil else saved.padding = v.padding end
            if v.size == "nil" then saved.size = nil else saved.size = v.size end
        end
    end
    db.layout17Before, db.layout17 = nil, nil
    return true
end

-- Moves the panels to where db says (out of a fight), and redraws what the layout touches.
local function Layout17Redraw()
    local db = ns.db
    for _, e in ipairs(ns.LAYOUT17) do
        for _, m in ipairs(ns.movables or {}) do
            if m.key == e.key and type(m.frame) == "table" then
                local p, s = db.pos[e.key], db.scale[e.key]
                pcall(function()
                    if s then m.frame:SetScale(s) else m.frame:SetScale(1) end
                    m.frame:ClearAllPoints()
                    if type(p) == "table" then m.frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
                    elseif m.home then m.frame:SetPoint(m.home[1], UIParent, m.home[2], m.home[3], m.home[4]) end
                end)
            end
        end
    end
    if ns.engine and ns.engine.Lay and ns.engine.bars then
        for k = 1, 3 do local bar = ns.engine.bars[k]; if bar then pcall(ns.engine.Lay, bar) end end
    end
    if ns.ApplyMinimapShape then pcall(ns.ApplyMinimapShape, ns) end
    if ns.ApplyBarDivider17 then pcall(ns.ApplyBarDivider17, ns) end
end
function ns:ApplyLayout17(back)
    if InCombatLockdown and InCombatLockdown() then
        if ns.AfterFight and ns:AfterFight("17.0 layout", function() ns:ApplyLayout17(back) end) then return true end
        return false
    end
    local keys = {}
    for _, e in ipairs(ns.LAYOUT17) do keys[#keys + 1] = e.key end
    if back then
        if not ns.Layout17Back(ns.db) then if ns.Print then ns:Print("No 17.0 layout to go back from.") end return false end
    else
        if ns.PushUndo then pcall(ns.PushUndo, ns, keys, nil, "the 17.0 layout") end
        local h = UIParent and UIParent.GetHeight and UIParent:GetHeight()
        ns.Layout17Into(ns.db, (type(h) == "number" and h > 0) and h or 768)
    end
    Layout17Redraw()
    return true
end
function ns:Layout17Command(text)
    local word = type(text) == "string" and text:match("^%s*(%a+)") or nil
    if word and word:lower() == "back" then
        if ns:ApplyLayout17(true) then ns:Print("Your panels are back where they were before the 17.0 layout.") end
        return
    end
    if ns:ApplyLayout17() then ns:Print("The 17.0 layout is on. |cffffff00/fgui layout17 back|r puts your panels back.") end
end

------------------------------------------------------------------------------------------
-- (17.0) The 17.0 build inside Fantasy Glass UI (FantasyGlassUI_Remastered, its studio and words): where it and
-- 16.x both have a feature, 17.0's takes its place (the user's choice, 1 January 2027). This is the core's side.
------------------------------------------------------------------------------------------
function ns.Remastered17()
    local F = rawget(_G, "FantasyGlassUI17")
    return (type(F) == "table" and type(F.dispatch) == "function") and F or nil
end
-- The bare /fgui and /fgui setup open the 17.0 studio and setup; /fgui classic opens the 16.x settings window.
function ns.To17(msg)
    local F = ns.Remastered17()
    if not F or type(msg) ~= "string" or (ns.IsSecret and ns:IsSecret(msg)) then return false end
    local word = msg:match("^%s*(%S*)") or ""
    word = word:lower()
    if word == "" or word == "setup" or word == "studio" or word == "hud" then
        F.dispatch(msg)
        return true
    end
    -- /fgui move places 17.0's frames (its Layout page, dragging on); /fgui move more moves the rest (minimap,
    -- bags, quest list, bars: the 16.x panels) as /fgui move always did
    if word == "move" then
        local rest = (msg:match("^%s*%S+%s*(.-)%s*$") or ""):lower()
        if rest == "more" or rest == "all" or rest == "panels" then ns:ToggleMove() else F.dispatch("move") end
        return true
    end
    return false
end

-- The 16.x features whose place 17.0's frames take, and the 17.0 setting that must be on for that: while the
-- 17.0 build is loaded and that setting is on, the 16.x feature stands aside (ConflictFor) and the game's own
-- frames for it are put away here, as 16.x put them away for its own.
ns.REPLACED17 = { unitFrames = "hud", ufParty = "party", raidFrames = "raid", playerCast = "playerCast" }
local function F17On(field)
    local F = ns.Remastered17()
    if not F then return false end
    local cur = type(F.current) == "table" and F.current or nil
    if cur and cur[field] ~= nil then return cur[field] == true end
    local d = F.settings and F.settings.fields and F.settings.fields[field]
    return d ~= nil and d.default == true
end
function ns.Replaced17(key)
    local field = ns.REPLACED17[key]
    if not field then return false end
    if key ~= "unitFrames" and not F17On("hud") then return false end
    return F17On(field)
end

local parked, hidden = {}, nil
local function Park(frame, on, keepEvents)
    if type(frame) ~= "table" or not frame.SetParent then return end
    if on and not parked[frame] then
        hidden = hidden or ns.hidden or CreateFrame("Frame")
        if not ns.hidden then hidden:Hide() end
        parked[frame] = { parent = frame:GetParent(), events = keepEvents }
        if not keepEvents and frame.UnregisterAllEvents then frame:UnregisterAllEvents() end
        frame:SetParent(hidden)
    elseif not on and parked[frame] then
        frame:SetParent(parked[frame].parent or UIParent)
        parked[frame] = nil
    end
end
-- Puts the game's frames away while 17.0's stand in for them, and back when they don't (out of a fight).
function ns:Park17()
    if not ns.Remastered17() then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    local units = ns.Replaced17("unitFrames")
    Park(_G.PlayerFrame, units, true)                -- (keeps its events: vehicle and class bits stay alive)
    Park(_G.TargetFrame, units)
    Park(_G.FocusFrame, units)
    Park(_G.PetFrame, units)
    local party = ns.Replaced17("ufParty")
    local pf = _G.PartyFrame
    if type(pf) == "table" then
        for i = 1, 4 do Park(pf["MemberFrame" .. i], party) end
        Park(pf, party)
    end
    Park(_G.CompactRaidFrameContainer, ns.Replaced17("raidFrames"))
    Park(_G.PlayerCastingBarFrame, ns.Replaced17("playerCast"), true)
    return true
end
if CreateFrame then
    local watch = CreateFrame("Frame")
    watch:RegisterEvent("PLAYER_ENTERING_WORLD")
    watch:RegisterEvent("PLAYER_REGEN_ENABLED")
    watch:SetScript("OnEvent", function() pcall(ns.Park17, ns) end)
    -- a change in the 17.0 studio (the HUD on or off) is seen within two seconds, out of a fight
    local last
    watch:SetScript("OnUpdate", function(self, dt)
        self.t = (self.t or 0) + dt
        if self.t < 2 then return end
        self.t = 0
        if not ns.Remastered17() then return end
        local now = tostring(ns.Replaced17("unitFrames")) .. tostring(ns.Replaced17("ufParty")) .. tostring(ns.Replaced17("raidFrames")) .. tostring(ns.Replaced17("playerCast"))
        if now ~= last then last = now; pcall(ns.Park17, ns) end
    end)
end
