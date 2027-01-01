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
-- (17.0 in Fantasy Glass UI: commands) The /fgui commands 17.0 answers where the core has the same word: 17.0's
-- does that job now. true: the word with anything after it; "bare": the word alone, so the core's longer forms
-- (/fgui alerts list, /fgui market trend 123, /fgui studio designer) keep working; a function: which rest goes to 17.0.
-- The core keeps the words whose 16.x command does a job 17.0 does not take (guide, bars, gallery, gold, plan...)
-- and the ones for the whole add-on (check, report, safe, undo). /fgui classic <command> runs the 16.x command;
-- /fgui17 <command> the 17.0 one.
ns.TO17 = { [""] = true, setup = true, hud = true, studio = "bare", layout = true, profiles = true, status = true,
            alerts = "bare", tools = "bare",
            windows = function(rest) return rest ~= "reset" end,
            -- /fgui set <17.0 setting> <value> is 17.0's; /fgui set <gear set> stays the core's equipment sets
            set = function(_, raw)
                local F, key = ns.Remastered17(), raw:match("^(%w+)%s+%S")
                return key ~= nil and F ~= nil and type(F.settings) == "table" and type(F.settings.fields) == "table"
                    and F.settings.fields[key] ~= nil
            end,
            rules = function(rest) return rest == "" or rest == "pause" or rest == "resume" end,
            move = function(rest) return rest ~= "more" and rest ~= "all" and rest ~= "panels" end }
local function Split(msg)
    local word, rest = msg:match("^%s*(%S*)%s*(.-)%s*$")
    return (word or ""):lower(), rest or ""
end
-- Whether 17.0 answers `msg` (what follows /fgui). Pure: the same with or without the 17.0 build.
function ns.Goes17(msg)
    if type(msg) ~= "string" then return false end
    local word, rest = Split(msg)
    local rule = ns.TO17[word]
    if rule == true then return true end
    if rule == "bare" then return rest == "" end
    if type(rule) == "function" then return rule(rest:lower(), rest) == true end
    return false
end
-- Every word the 17.0 build answers (its F.command, FantasyGlassUI_Remastered/Bootstrap/Launch.lua): a word the core
-- does not have goes to 17.0 only when it is one of these, so the core's pack words and "did you mean" still work.
ns.WORDS17 = {}
for w in ("access actions activity alerts allocation alternatives analytics atlas auras aurawatch backup bags bands bank "
    .. "bars basket batches bearing benchmarks bezels bindings board book budget budgetbook bundles calibrate cancel castart "
    .. "casts castwatch check checks client collection comfort compare compass compatibility components cooldowns copy copyfrom "
    .. "course design diagnose duty equipment equipped errands exchange experience field fit floors forget formation funding "
    .. "gallery gear goals gold groups guide handoff help holdings hud import ink inspector install itinerary journal kits "
    .. "layers layout layouts ledger legacy legacyreview legs library market migrate move notices objectives offers overview "
    .. "packs pairreview pantry perf performance pin places plan position preflight preset pressure profiler profiles "
    .. "profiles16 projects pulse questmap quests quiet quotes reading recap recipes recover recovery rehearse remember "
    .. "reorder report resources restore restoreview resume retest review roster rules runs runtime safe scenes search "
    .. "sections set settings setup share shareview showcase signals signatures slot stability stacks stars status stock "
    .. "studio styles supplies swatches textsize thresholds timeline tools track transfer transitions trends triage trial "
    .. "undo units vault versions vitality warnings watch where windows wizard workbench"):gmatch("%S+") do ns.WORDS17[w] = true end
function ns.Knows17(msg)
    if type(msg) ~= "string" or not ns.Remastered17() then return false end
    return ns.WORDS17[(Split(msg))] == true
end
-- The bare /fgui, /fgui setup and the words above go to 17.0; /fgui move more moves the 16.x panels (minimap,
-- bags, quest list, bars) as /fgui move always did. Returns true when 17.0 took it, or the 16.x command to run
-- when it was /fgui classic <command>.
function ns.To17(msg)
    local F = ns.Remastered17()
    if not F or type(msg) ~= "string" or (ns.IsSecret and ns:IsSecret(msg)) then return false end
    local word, rest = Split(msg)
    if word == "classic" and rest ~= "" then return rest end
    if word == "move" and not ns.Goes17(msg) then ns:ToggleMove() return true end
    if not ns.Goes17(msg) then return false end
    F.dispatch(word == "move" and "move" or msg)
    return true
end

-- (17.0 in Fantasy Glass UI: the doors) The minimap button, the info bar and the key bindings open 17.0's studio
-- (and its placement) as /fgui does. In the core's safe mode they open the 16.x window, where the fix is made.
function ns.Open17(word)
    local F = ns.Remastered17()
    if not F or ns.safeMode then return false end
    F.dispatch(word or "")
    return true
end
-- /fgui safe: 17.0's frames go into its safe mode with the rest of the add-on, and come back with it.
function ns.Safe17(on)
    local F = ns.Remastered17()
    if not F then return false end
    F.dispatch(on and "safe" or "resume")
    return true
end

-- (17.0 in Fantasy Glass UI: one help) What 17.0 adds to /fgui help, first in the list. The core's lines for a
-- command 17.0 now answers are shown as /fgui classic <command>, which still runs the 16.x one.
ns.HELP17 = {
    { "/fgui", "the 17.0 studio: your frames, design and layout" },
    { "/fgui setup", "the 17.0 guided setup" },
    { "/fgui move", "place the 17.0 frames (drag, then Review and Apply to keep it)" },
    { "/fgui studio", "the 17.0 studio settings" },
    { "/fgui hud on", "the 17.0 frames on (off: the game's own, or the 16.x frames after a /reload)" },
    { "/fgui search <words>", "find a 17.0 setting" },
    { "/fgui layout", "17.0 placement: where the frames sit and how they fit" },
    { "/fgui units", "17.0 frame presets" },
    { "/fgui formation", "raid formation" },
    { "/fgui status", "how 17.0 is doing" },
    { "/fgui profiles", "17.0 profiles: copy from a character, history" },
    { "/fgui resume", "17.0 out of its safe mode" },
    { "/fgui classic", "the 16.x settings window" },
    { "/fgui classic <command>", "the 16.x command of that name" },
    { "/fgui17 <command>", "a 17.0 command, whatever the core has" },
}
function ns.Help17(lines)
    if not ns.Remastered17() then return lines end
    local out, have = { { "Fantasy Glass UI 17.0" } }, {}
    for _, l in ipairs(ns.HELP17) do out[#out + 1] = { l[1], l[2] }; have[l[1]] = true end
    for _, l in ipairs(lines or {}) do
        local rest = l[2] and type(l[1]) == "string" and l[1]:match("^/fgui%s*(.-)$")
        local cmd = rest and rest:gsub("%s*[%[<].*$", "")
        if cmd and ns.Goes17(cmd) then
            local classic = "/fgui classic" .. (rest ~= "" and " " .. rest or "")
            if not have[classic] then out[#out + 1] = { classic, l[2] } end      -- (17.0's own line says it already)
        elseif not have[l[1]] then out[#out + 1] = l end
    end
    return out
end

-- The 16.x features whose place 17.0's frames take, and the 17.0 setting that must be on for that: while the
-- 17.0 build is loaded and that setting is on, the 16.x feature stands aside (ConflictFor) and the game's own
-- frames for it are put away here, as 16.x put them away for its own. A string is a setting that is on or off;
-- a table names the setting and the values that take the job ({ "auraView", Player = true, Both = true }).
--   auraBuffs: 17.0's aura strip shows your buffs (auraView Player or Both), so 16.x's buff row stands aside
--     (its debuff row stays: 17.0 shows no debuffs of yours)
--   classBar: 17.0's class resource strip (resources) takes the place of 16.x's class bar (which, with no 16.x
--     player frame to sit under, would float at the middle of the screen)
--   ufFocus, ufPet: 17.0 shows the focus and the pet as linked rows only when Linked units includes them; the
--     game's focus and pet frames are put away only then
--   ufBoss, ufArena: (17.0 in Fantasy Glass UI: boss and arena frames) 17.0's own boss and arena frames
--     (bossFrames, arenaFrames; on by default), or its opponent rows (Linked units set to Opponents); with neither,
--     the game's stay. { any = { ... } }: any one of the wants listed.
ns.REPLACED17 = { unitFrames = "hud", ufParty = "party", raidFrames = "raid", playerCast = "playerCast",
                  auraBuffs = { "auraView", Player = true, Both = true }, classBar = "resources",
                  ufFocus = { "links", All = true, Focus = true }, ufPet = { "links", All = true, Pet = true },
                  ufBoss = { any = { "bossFrames", { "links", Opponents = true } } },
                  ufArena = { any = { "arenaFrames", { "links", Opponents = true } } } }

-- (17.0 in Fantasy Glass UI: before 17.0 reads its settings) 16.x starts its features at login before 17.0 has read
-- the character's settings, so until then the character's saved row is read directly (as 17.0 will read it): a
-- player who turned the HUD off keeps 16.x's frames from the first login on. Returns the saved value (nil when
-- none) and whether that character is in 17.0's safe mode.
local function Saved17(F, field)
    local D, C = type(F.store) == "table" and F.store, type(F.client) == "table" and F.client
    if not D or not C or type(D.schema) ~= "number" or type(C.character) ~= "function" then return nil, false end
    local ok, who = pcall(C.character)
    if not ok or type(who) ~= "string" then return nil, false end
    for v = D.schema, 1, -1 do
        local db = rawget(_G, "FantasyGlassUIRemastered" .. (v == 1 and "" or v) .. "DB")
        local row = type(db) == "table" and type(db.characters) == "table" and db.characters[who]
        if type(row) == "table" then
            local value
            if type(row.prefs) == "table" then value = row.prefs[field] end   -- (false is a value: the HUD turned off)
            return value, row.safe == true
        end
    end
    return nil, false
end
-- The value 17.0's frames draw with, or nil when they draw nothing (the build is not loaded, or is in its safe
-- mode: then its frames are put away and 16.x's stand in).
function ns.Setting17(field)
    local F = ns.Remastered17()
    if not F then return nil end
    local d = F.settings and F.settings.fields and F.settings.fields[field]
    local ready = type(F.health) == "table" and type(F.health.ready) == "table" and F.health.ready.inspected
    if ready and type(F.current) == "table" then
        if F.safe then return nil end
        if F.current[field] ~= nil then return F.current[field] end
        return d and d.default
    end
    local saved, safe = Saved17(F, field)
    if safe then return nil end
    if saved ~= nil then return saved end
    return d and d.default
end
local function Takes17(want)
    if type(want) == "table" and type(want.any) == "table" then
        for _, w in ipairs(want.any) do if Takes17(w) then return true end end
        return false
    end
    local field = type(want) == "table" and want[1] or want
    local v = ns.Setting17(field)
    if type(want) == "table" then return v ~= nil and want[v] == true end
    return v == true
end
function ns.Replaced17(key)
    local want = ns.REPLACED17[key]
    if not want then return false end
    if key ~= "unitFrames" and not Takes17("hud") then return false end
    return Takes17(want)
end

local parked, hidden = {}, nil
-- (17.0 in Fantasy Glass UI: the game's frames come back working) A frame put away here keeps its events: it is
-- only under a hidden parent, so when the HUD goes off it comes back and updates as before (a frame whose events
-- were taken away would come back frozen).
local function Park(frame, on)
    if type(frame) ~= "table" or not frame.SetParent then return end
    if on and not parked[frame] then
        hidden = hidden or ns.hidden or CreateFrame("Frame")
        if not ns.hidden then hidden:Hide() end
        parked[frame] = { parent = frame:GetParent() }
        frame:SetParent(hidden)
    elseif not on and parked[frame] then
        frame:SetParent(parked[frame].parent or UIParent)
        parked[frame] = nil
    end
end
ns.Parked17 = function(frame) return parked[frame] ~= nil end
-- Puts the game's frames away while 17.0's stand in for them, and back when they don't (out of a fight).
function ns:Park17()
    if not ns.Remastered17() then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    local units = ns.Replaced17("unitFrames")
    Park(_G.PlayerFrame, units)
    Park(_G.TargetFrame, units)
    Park(_G.FocusFrame, units and ns.Replaced17("ufFocus"))   -- (17.0 in Fantasy Glass UI: only while 17.0 shows them)
    Park(_G.PetFrame, units and ns.Replaced17("ufPet"))
    local party = ns.Replaced17("ufParty")
    local pf = _G.PartyFrame
    if type(pf) == "table" then
        for i = 1, 4 do Park(pf["MemberFrame" .. i], party) end
        Park(pf, party)
    end
    Park(_G.CompactRaidFrameContainer, ns.Replaced17("raidFrames"))
    Park(_G.PlayerCastingBarFrame, ns.Replaced17("playerCast"))
    -- (17.0 in Fantasy Glass UI: opponents) 17.0's opponent rows stand in for the game's boss and arena frames
    local bosses = ns.Replaced17("ufBoss")
    for i = 1, 8 do Park(_G["Boss" .. i .. "TargetFrame"], bosses) end
    Park(_G.BossTargetFrameContainer, bosses)
    -- (17.0 in Fantasy Glass UI: boss and arena frames) the game's arena frames can come with the game's arena add-on,
    -- after login: the watch below looks again when an add-on loads
    Park(_G.ArenaEnemyFramesContainer, ns.Replaced17("ufArena"))
    return true
end
if CreateFrame then
    local watch = CreateFrame("Frame")
    watch:RegisterEvent("PLAYER_ENTERING_WORLD")
    watch:RegisterEvent("PLAYER_REGEN_ENABLED")
    watch:RegisterEvent("ADDON_LOADED")          -- (17.0 in Fantasy Glass UI: the game's arena frames load later)
    watch:SetScript("OnEvent", function(self, event)
        if event == "PLAYER_ENTERING_WORLD" and not self.since then self.since = GetTime and GetTime() end
        pcall(ns.Park17, ns)
    end)
    -- a change in the 17.0 studio (the HUD on or off) is seen within two seconds, out of a fight
    local last
    watch:SetScript("OnUpdate", function(self, dt)
        self.t = (self.t or 0) + dt
        if self.t < 2 then return end
        self.t = 0
        if not ns.Remastered17() then return end
        local now = ""
        for _, key in ipairs({ "unitFrames", "ufParty", "raidFrames", "playerCast", "ufFocus", "ufPet", "ufBoss", "ufArena" }) do now = now .. tostring(ns.Replaced17(key)) end
        if now ~= last then last = now; pcall(ns.Park17, ns) end
        local settled = self.since and GetTime and (GetTime() - self.since) > 15      -- (the features that start after the loading screen have)
        local other = ns.steppedAside and ns.steppedAside.unitFrames
        local wanted = ns.db and ns.db.unitFrames and not (other and other ~= "FantasyGlassUI_Remastered")
            and not (ns.healthOff and ns.healthOff.unitFrames) and not (ns.initializationFailures and ns.initializationFailures.unitFrames)
        local note = settled and ns.Reload17Note(ns.Replaced17("unitFrames"), ns.loaded and ns.loaded.unitFrames, wanted, self.said)
        if note then self.said = true; if ns.Print then ns:Print(note) end end
    end)
end
-- (17.0 in Fantasy Glass UI: the HUD switched in a session) 16.x's frames start or stand aside only at login: when
-- the 17.0 HUD is switched so that the wrong ones are up (both, or the game's where 16.x's would be), one line
-- asks for a /reload. `said`: it was said this session.
function ns.Reload17Note(replaced, loaded, wanted, said)
    if said then return nil end
    if (replaced and loaded) or (not replaced and not loaded and wanted) then
        return "The 17.0 frames were switched on or off: type /reload to put the right frames in place."
    end
    return nil
end
