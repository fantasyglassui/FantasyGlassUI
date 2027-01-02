local _, ns = ...
------------------------------------------------------------------------------------------
-- (17.0) 17.0 everywhere, in its look (follow17). While the 17.0 build (FantasyGlassUI17) is loaded, the 16.x
-- panels it never had (chat, bags, the quest tracker, the minimap, the bars, the windows) wear its design:
--   one source of truth: 16.x's theme is the Signature design of 17.0's chosen design, with 17.0's own accent and
--     backing; the player's own 16.x theme is kept (db.follow17Keep) and comes back when 17.0 is turned off
--   17.0's art on the 16.x panels: the design's ornament as the divider of the tracker and the quest log (Skin.lua's
--     ns:Divider asks ns.Ornament17), along the top of chat and as the header of our windows; 17.0's window skin
--     (Menu\Corner, Menu\Enamel, Menu\Shade) on the windows 16.x dresses.
--   one grid, one corner style: 17.0's panel metrics (ns.PANEL17) on every 16.x panel: square (radius 0), one 1 px
--     line for the border, 17.0's inner edge 4 px in, corners on the 4 px grid, the list padding on it, the design's
--     ornament as the rule under a title; the quest tracker and chat take the corners and the edge on their own backing.
-- Loaded last, so its palette hook is the outermost. Only colours and our own textures; nothing in a fight.
------------------------------------------------------------------------------------------
local type, pairs, ipairs, pcall, tostring, math = type, pairs, ipairs, pcall, tostring, math

-- Each 17.0 design and the 16.x Signature design it is (SignatureThemes.lua).
ns.FOLLOW17_THEMES = {
    Obsidian = "SIG_OBSIDIAN", Glacier = "SIG_GLACIER", Sapphire = "SIG_SAPPHIRE",
    ["Royal Sovereign"] = "SIG_ROYAL_SOVEREIGN", Dragonfire = "SIG_DRAGONFIRE", ["Emerald Grove"] = "SIG_EMERALD_GROVE",
    Astral = "SIG_ASTRAL", Eclipse = "SIG_ECLIPSE", Aurora = "SIG_AURORA",
}
function ns.Follow17Key(design)
    return type(design) == "string" and ns.FOLLOW17_THEMES[design] or nil
end

local function Same(a, b)
    return type(a) == "table" and type(b) == "table" and a[1] == b[1] and a[2] == b[2] and a[3] == b[3]
end
local function Copy(c) return type(c) == "table" and { c[1], c[2], c[3] } or false end

-- Puts 17.0's `design` (with its `accent`, { r, g, b }) into db as the 16.x theme, keeping the player's own theme
-- the first time. Pure on db. Returns true when db changed.
function ns.Follow17Into(db, design, accent)
    local key = ns.Follow17Key(design)
    if type(db) ~= "table" or not key or type(accent) ~= "table" then return false end
    if type(db.follow17Keep) ~= "table" then
        db.follow17Keep = { theme = db.theme or false, accent = db.accent or false, customAccent = Copy(db.customAccent) }
    end
    local changed = db.theme ~= key or db.accent ~= "CUSTOM" or not Same(db.customAccent, accent)
    db.theme, db.accent, db.customAccent = key, "CUSTOM", Copy(accent)
    db.follow17Design = design
    return changed
end
-- The player's own 16.x theme back. Pure on db. Returns true when there was one to put back.
function ns.Follow17Back(db)
    local keep = type(db) == "table" and db.follow17Keep
    if type(keep) ~= "table" then return false end
    db.theme = keep.theme or nil
    db.accent = keep.accent or nil
    db.customAccent = Copy(keep.customAccent) or nil
    db.follow17Keep, db.follow17Design = nil, nil
    return true
end

-- 17.0's design now: its name and { family, accent, backing, band }; until 17.0 has read its settings, the one
-- followed last time (so the login builds the right family at once).
local function Design17(liveOnly)
    local F = ns.Remastered17 and ns.Remastered17()
    local designs = F and type(F.style) == "table" and F.style.designs
    if type(designs) ~= "table" then return nil end
    local cur = type(F.current) == "table" and F.current or nil
    local d = cur and cur.design
    if type(d) == "string" and designs[d] then return d, designs[d] end
    if liveOnly then return nil end
    d = type(ns.db) == "table" and ns.db.follow17Design
    if type(d) == "string" and designs[d] then return d, designs[d] end
    return nil
end
function ns.Follow17On()
    return type(ns.db) == "table" and ns.db.follow17 ~= false and Design17() ~= nil
end
local function Fighting() return InCombatLockdown and InCombatLockdown() and true or false end

-- The palette: every rebuild of it (ns:ApplyTheme) lands on 17.0's design while following, and on the player's own
-- theme once 17.0 is off; the design's own backing is the panels' colour (not on a day or high-contrast version).
do
    local build = ns.BuildPalette
    if type(build) == "function" then
        function ns:BuildPalette(...)
            local db = ns.db
            local d, spec
            if type(db) == "table" then
                if db.follow17 ~= false then d, spec = Design17() end
                if d then ns.Follow17Into(db, d, spec[2])
                elseif db.follow17Keep and (db.follow17 == false or not (ns.Remastered17 and ns.Remastered17())) then ns.Follow17Back(db) end
            end
            ns.follow17Design = d
            local key = d and ns.Follow17Key(d)
            local base = key and ns.themes and ns.themes[key]
            local worn = key and ns.SignatureWorn16 and ns.SignatureWorn16(key) or key
            if not (base and worn == key and type(spec[3]) == "table") then return build(self, ...) end
            local lent = {}
            for k, v in pairs(base) do lent[k] = v end
            lent.bg = { spec[3][1], spec[3][2], spec[3][3] }
            ns.themes[key] = lent
            local ok, err = pcall(build, self, ...)
            ns.themes[key] = base
            if not ok then error(err, 0) end
        end
    end
end

------------------------------------------------------------------------------------------
-- 17.0's art on the 16.x panels.
------------------------------------------------------------------------------------------
local ART = "Interface\\AddOns\\FantasyGlassUI\\"
function ns.Ornament17Path(design)
    return type(design) == "string" and ns.FOLLOW17_THEMES[design] and (ART .. "Ornaments\\" .. design:lower():gsub(" ", "_")) or nil
end
function ns.Ornament17()
    if not ns.Follow17On() then return nil end
    return ns.Ornament17Path((Design17()))
end
-- A divider (ns:Divider) wearing the ornament: its own colours, tall enough to show; back as it was without it.
function ns.Ornament17Divider(t, art)
    if type(t) ~= "table" then return end
    if art then
        if not rawget(t, "sc17") then
            local h = t.GetHeight and t:GetHeight()
            rawset(t, "sc17", { h = type(h) == "number" and h or nil, blend = t.GetBlendMode and t:GetBlendMode() or nil })
        end
        ns:Unpaint(t, "SetVertexColor")
        t:SetVertexColor(1, 1, 1, 1)
        if t.SetBlendMode then t:SetBlendMode("BLEND") end
        local h = rawget(t, "sc17").h
        if h and h < 12 then t:SetHeight(12) end
    elseif rawget(t, "sc17") then
        local keep = rawget(t, "sc17")
        rawset(t, "sc17", nil)
        if keep.h then t:SetHeight(keep.h) end
        if keep.blend and t.SetBlendMode then t:SetBlendMode(keep.blend) end
        ns:Paint(t, "SetVertexColor", "@second", rawget(t, "scDividerAlpha") or 0.9)
    end
end

-- 17.0's trim colour: its title ink lifted toward white (Finish.lua: mix(title, white, .32)).
function ns.Trim17Color(accent)
    if type(accent) ~= "table" then return 1, 1, 1 end
    return accent[1] * 0.68 + 0.32, accent[2] * 0.68 + 0.32, accent[3] * 0.68 + 0.32
end

-- (17.0: one grid, one corner style) 17.0's panel metrics, worn by every 16.x panel while following: square (the
-- corner art carries the shape: radius 0), a 1 px border, 17.0's inner edge line 4 px in (Finish.lua Z.edge, at a
-- third of the trim colour), corners of at most 28 px and everything on a 4 px grid; the list windows' padding
-- (WindowChrome.lua ns.ChromeSpacing: 12 at the sides, the content 44 down, the title 12 down and centred, the note
-- 8 up) and the design's ornament as the rule under a title, 4 px below it. The branches that read these are in
-- WindowChrome.lua (ThemeRadius, ChromeSpacing) and ThemeLooks.lua (ThemeEdgeWeight); off, 16.x's own values.
ns.PANEL17 = { radius = 0, border = 1, grid = 4, pad = 12, top = 44, titleY = -12, note = 8, align = "CENTER",
               corner = 28, tipCorner = 16, edge = 4, rule = 4, timer = 12 }
function ns.Grid17(v)
    v = tonumber(v) or 0
    if v ~= v or v <= 0 then return 0 end
    return math.floor(v / 4) * 4
end
-- Whether the 16.x panels wear 17.0's metrics now (the branches ask this; false puts 16.x's own back).
function ns.Follow17Panels() return ns.Follow17On() end

-- The window skin: on each window 16.x dresses (not the plain strips), 17.0's corner filigree, its enamel and shade,
-- its inner edge, the design's ornament along the top and under the title. Made once per window (out of a fight),
-- shown while following. A "lite" panel (the quest tracker, chat: their own see-through backing) takes the corners
-- and the edge only, on its own backing (opts.anchor) when that is not the frame.
local trimmed = setmetatable({}, { __mode = "k" })
local waiting = setmetatable({}, { __mode = "k" })
local CORNERS = { { "TOPLEFT", 0, 1, 0, 1 }, { "TOPRIGHT", 1, 0, 0, 1 }, { "BOTTOMLEFT", 0, 1, 1, 0 }, { "BOTTOMRIGHT", 1, 0, 1, 0 } }
local function Size(frame)
    local w, h = ns.SafeWidth and ns.SafeWidth(frame) or 0, 0
    local ok, v = pcall(frame.GetHeight, frame)
    if ok and type(v) == "number" and not (ns.IsSecret and ns:IsSecret(v)) then h = v end
    if type(w) ~= "number" or (ns.IsSecret and ns:IsSecret(w)) then w = 0 end
    return w, h
end
-- The corner's side for a panel w x h: on the grid, at most 28, a fifth of the smaller side; 0 below 12.
function ns.Corner17(w, h)
    local side = ns.Grid17(math.min(ns.PANEL17.corner, (tonumber(w) or 0) / 5, (tonumber(h) or 0) / 5))
    return side >= 12 and side or 0
end
local function Pieces(list, on)                                 -- 16.x's own pieces: hidden while following, back after
    if type(list) ~= "table" then return end
    for _, p in ipairs(list) do if type(p) == "table" and p.SetAlpha then p:SetAlpha(on and 0 or 1) end end
end
local function Fit(frame)
    local t = trimmed[frame]
    if not t or Fighting() then return end
    local on = ns.Follow17On()
    local w, h = Size(t.anchor)
    local d, spec = Design17()
    local r, g, b = ns.Trim17Color(spec and spec[2])
    local side = ns.Corner17(w, h)
    for _, c in ipairs(t.corners) do
        c:SetSize(math.max(1, side), math.max(1, side))
        c:SetVertexColor(r, g, b, 0.94)
        c:SetShown(on and side > 0)
    end
    for _, e in ipairs(t.edge) do
        e:SetVertexColor(r, g, b, 0.33)
        e:SetShown(on and w >= 24 and h >= 24)
    end
    if not t.lite then
        local bg = spec and spec[3] or { 0, 0, 0 }
        t.enamel:SetVertexColor(bg[1] * 0.7 + 0.024, bg[2] * 0.7 + 0.036, bg[3] * 0.7 + 0.06, ns.windowAlpha or 0.95)
        t.enamel:SetShown(on)
        t.shade:SetHeight(math.max(1, h * 0.45))
        t.shade:SetShown(on)
        local art = on and ns.Ornament17Path(d)
        if art and w >= 200 then
            t.ornament:SetTexture(art)
            t.ornament:SetSize(ns.Grid17(math.min(280, w * 0.5)), 12)
            t.ornament:Show()
        else
            t.ornament:Hide()
        end
        if t.rule then
            if art and w >= 160 then
                t.rule:SetTexture(art)
                t.rule:SetSize(ns.Grid17(math.min(200, w * 0.4)), 12)
                t.rule:Show()
            else
                t.rule:Hide()
            end
        end
    end
    Pieces(rawget(frame, "suiCorners"), on)                     -- (16.x's own corner brackets give way to 17.0's)
    Pieces(rawget(frame, "suiMetal"), on)                       -- (and its metal bevel: 17.0 has one line)
    local heavy = rawget(frame, "suiHeavyRim")                  -- (and the heavy rim: ThemeEdgeWeight is 1 while following)
    if type(heavy) == "table" then
        local show = not on and ns.ThemeEdgeWeight and ns.ThemeEdgeWeight() >= 2 or false
        for _, p in ipairs(heavy) do if type(p) == "table" and p.SetShown then p:SetShown(show) end end
    end
end
local function Trim(frame, opts)
    if trimmed[frame] then return Fit(frame) end
    if Fighting() then waiting[frame] = opts or true; return end
    opts = type(opts) == "table" and opts or {}
    local anchor = opts.anchor or frame
    local t = { corners = {}, edge = {}, anchor = anchor, lite = opts.lite and true or false }
    for i, c in ipairs(CORNERS) do
        local tex = frame:CreateTexture(nil, "OVERLAY", nil, 6)
        tex:SetTexture(ART .. "Menu\\Corner")
        tex:SetTexCoord(c[2], c[3], c[4], c[5])
        local x, y = (c[2] == 0) and 1 or -1, (c[4] == 0) and -1 or 1
        tex:SetPoint(c[1], anchor, c[1], x, y)
        t.corners[i] = tex
    end
    local inset = ns.PANEL17.edge                                -- (17.0's inner edge: four 1 px lines, 4 px in)
    for i, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
        local e = frame:CreateTexture(nil, "BORDER", nil, 6)
        e:SetTexture(ns.FLAT or "Interface\\Buttons\\WHITE8X8")
        if i <= 2 then
            local y = (side == "TOP") and -inset or inset
            e:SetPoint(side .. "LEFT", anchor, side .. "LEFT", inset, y)
            e:SetPoint(side .. "RIGHT", anchor, side .. "RIGHT", -inset, y)
            e:SetHeight(ns.PANEL17.border)
        else
            local x = (side == "LEFT") and inset or -inset
            e:SetPoint("TOP" .. side, anchor, "TOP" .. side, x, -inset)
            e:SetPoint("BOTTOM" .. side, anchor, "BOTTOM" .. side, x, inset)
            e:SetWidth(ns.PANEL17.border)
        end
        e.edge17 = true
        t.edge[i] = e
    end
    local made = {}
    for _, p in ipairs(t.corners) do made[#made + 1] = p end
    for _, p in ipairs(t.edge) do made[#made + 1] = p end
    if not t.lite then
        t.enamel = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
        t.enamel:SetTexture(ART .. "Menu\\Enamel")
        t.enamel:SetPoint("TOPLEFT", 1, -1)
        t.enamel:SetPoint("BOTTOMRIGHT", -1, 1)
        t.shade = frame:CreateTexture(nil, "BACKGROUND", nil, 3)
        t.shade:SetTexture(ART .. "Menu\\Shade")
        t.shade:SetVertexColor(0, 0, 0, 0.28)
        t.shade:SetPoint("BOTTOMLEFT", 1, 1)
        t.shade:SetPoint("BOTTOMRIGHT", -1, 1)
        t.ornament = frame:CreateTexture(nil, "OVERLAY", nil, 5)
        t.ornament:SetPoint("CENTER", frame, "TOP", 0, 0)
        made[#made + 1], made[#made + 2], made[#made + 3] = t.enamel, t.shade, t.ornament
        local title = rawget(frame, "title")                     -- (the header: the design's ornament as its rule)
        if type(title) == "table" and title.GetText then
            t.rule = frame:CreateTexture(nil, "ARTWORK", nil, 2)
            t.rule:SetPoint("TOP", title, "BOTTOM", 0, -ns.PANEL17.rule)
            rawset(frame, "title17", t.rule)
            made[#made + 1] = t.rule
        end
    end
    for _, p in ipairs(made) do p.sui, p.ignoreInLayout = true, true end
    trimmed[frame] = t
    if ns.HookScriptOn then ns:HookScriptOn("17.0 look", frame, "OnSizeChanged", Fit) end
    Fit(frame)
end
do
    local chrome = ns.ChromeDress
    function ns.ChromeDress(frame, plain, ...)
        if chrome then pcall(chrome, frame, plain, ...) end
        if type(frame) ~= "table" or not frame.CreateTexture then return end
        if plain then
            if rawget(frame, "sui17Panel") == "lite" then pcall(Trim, frame, { lite = true }) end   -- (the quest tracker)
            return
        end
        pcall(Trim, frame)
    end
end

-- The ornament along the top of each chat window (over its own background, behind the words).
local chatMarks = {}
local function ChatOrnaments()
    local art = ns.Ornament17()
    local max = Constants and Constants.ChatFrameConstants and Constants.ChatFrameConstants.MaxChatWindows or 10
    for i = 1, max do
        local chat = _G["ChatFrame" .. i]
        local fill = type(chat) == "table" and rawget(chat, "suiChatFill")
        if fill and chat.CreateTexture then pcall(Trim, chat, { anchor = fill, lite = true }) end   -- (17.0's corners and edge)
        if fill then
            local t = chatMarks[i]
            if art and not t then
                t = chat:CreateTexture(nil, "BORDER", nil, 1)
                t:SetPoint("CENTER", fill, "TOP", 0, 0)
                t:SetSize(240, 13)
                t.sui = true
                chatMarks[i] = t
            end
            if t then
                if art then t:SetTexture(art) end
                t:SetShown(art ~= nil and (ns.db.chatBg or 25) > 0)
            end
        end
    end
end

-- Everything above drawn again (out of a fight): the palette when 17.0's design or the switch changed, then the art.
-- A change of family finishes after a /reload; Retheme says so in one line. Never reloads by itself.
function ns:ApplyFollow17()
    if Fighting() then return false end
    local db = ns.db
    if type(db) ~= "table" then return false end
    local d = db.follow17 ~= false and Design17(true) or nil
    local restore = db.follow17Keep and (db.follow17 == false or not (ns.Remastered17 and ns.Remastered17()))
    local stale = d and (ns.follow17Design ~= d or db.theme ~= ns.Follow17Key(d))
    if (restore or stale or (db.follow17 == false and ns.follow17Design)) and ns.Retheme then pcall(ns.Retheme, ns) end
    for f, opts in pairs(waiting) do waiting[f] = nil; pcall(Trim, f, opts) end
    for f in pairs(trimmed) do pcall(Fit, f) end
    pcall(ChatOrnaments)
    if ns.ApplySpacing17 then pcall(ns.ApplySpacing17) end      -- (16.x's inner spacing: on 17.0's grid, or back)
    local panels = ns.Follow17Panels() and true or false         -- (the radius and list spacing branches: laid out again)
    if panels ~= ns.panels17Worn then
        ns.panels17Worn = panels
        if ns.ApplyWindowChrome then pcall(ns.ApplyWindowChrome, ns) end
    end
    if ns.RefreshSignatureDividers then pcall(ns.RefreshSignatureDividers) end
    return true
end

if CreateFrame then
    local watch = CreateFrame("Frame")
    watch:RegisterEvent("PLAYER_LOGIN")
    watch:RegisterEvent("PLAYER_REGEN_ENABLED")
    local ready = false
    -- a new design picked in the 17.0 studio (or the switch) is seen within two seconds, out of a fight
    -- (17.0 speed: on the shared two-second ticker, ns:Every, from the moment it is ready)
    local last
    local function Check()
        if not ready or type(ns.db) ~= "table" or Fighting() then return end
        local now = tostring(ns.db.follow17 ~= false) .. tostring((Design17(true))) .. tostring(ns.db.theme)
        if now ~= last then last = now; pcall(ns.ApplyFollow17, ns) end
    end
    watch:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_LOGIN" then
            if ns.After then ns:After(2, function()
                ready = true; pcall(ns.ApplyFollow17, ns)
                if ns.Every then ns:Every(2, "17.0 look", Check) end
            end) end
        elseif ready then
            pcall(ns.ApplyFollow17, ns)
        end
    end)
end

------------------------------------------------------------------------------------------
-- (17.0: 16.x's inner spacing on 17.0's grid) While following, the content of the bags and the bank, chat, the
-- quest log and tracker, and the game windows 16.x dresses (character, spellbook) sits on 17.0's 4 px grid with
-- ns.PANEL17's padding. Each file keeps its own 16.x numbers in a table (ns.SPACING16[window] = { name = { kind,
-- 16.x value } }) and asks ns.Inset17(kind, value): 17.0's value for that kind while following, 16.x's own
-- otherwise, so follow17 off gives back exactly what 16.x had. Slot and button sizes never change, only margins,
-- gaps and insets. What is worn only changes out of a fight (ns.ApplySpacing17, from ns:ApplyFollow17): during one
-- every window keeps what it had, and the relayouts (ns.OnSpacing17) run once it ends.
------------------------------------------------------------------------------------------
local CONTROL = 22                                              -- (a 16.x control row: the search box, a button)
local function Up(v) return math.ceil(v / 4) * 4 end
ns.INSET17 = {
    pad    = function(P) return P.pad end,                      -- content from a window's side (and its bottom)
    gap    = function(P) return P.grid end,                     -- between slots, tabs, rows, buttons in a row
    space  = function(P) return 2 * P.grid end,                 -- a control from its neighbour, a label's indent
    edge   = function(P) return 2 * P.edge end,                 -- a small control (close, a footer button) from the border
    line   = function(P) return P.edge end,                     -- chat's backing beyond its words, a plate's inset
    title  = function(P) return -P.titleY end,                  -- a title from the top
    row    = function(P) return P.top - 2 * P.grid end,         -- the row under the title (the search box, the rule)
    top    = function(P) return P.top end,                      -- content under a title
    head   = function(P) return Up(P.top - 2 * P.grid + CONTROL + P.grid) end,   -- content under a title and a control row
    strip  = function(P) return Up(34 + 2 * P.grid) end,        -- a row of 34 px slot buttons and the space under it
    header = function(P) return 4 * P.grid end,                 -- a section heading's height
    para   = function(P) return P.pad end,                      -- between paragraphs
    block  = function(P) return 2 * P.pad + P.grid end,         -- content above a button row
    foot   = function(P) return P.note end,                     -- footer text and buttons from the bottom
    footer = function(P) return Up(P.note + CONTROL) end,       -- the room kept for the footer row
}
-- 17.0's value for `kind`, or nil for a kind it does not know.
function ns.Inset17Value(kind)
    local f = ns.INSET17[kind]
    return f and f(ns.PANEL17) or nil
end
local spacingFns, spacingNames = {}, {}
local function Worn()
    if ns.spacing17Worn == nil and not Fighting() then ns.spacing17Worn = ns.Follow17Panels() and true or false end
    return ns.spacing17Worn == true
end
function ns.Inset17(kind, default)
    if Worn() then
        local v = ns.Inset17Value(kind)
        if v then return v end
    end
    return default
end
-- A window's relayout, run (out of a fight) each time the spacing worn changes. One per name.
function ns.OnSpacing17(name, fn)
    if type(name) ~= "string" or type(fn) ~= "function" then return end
    if not spacingFns[name] then spacingNames[#spacingNames + 1] = name end
    spacingFns[name] = fn
end
-- Puts 17.0's spacing on (or 16.x's back) and lays the windows out again. Never in a fight: false, and the
-- change waits for the fight's end (ns:ApplyFollow17 runs again on PLAYER_REGEN_ENABLED).
function ns.ApplySpacing17()
    if Fighting() then return false end
    local want = ns.Follow17Panels() and true or false
    if want == ns.spacing17Worn then return true end
    ns.spacing17Worn = want
    for _, name in ipairs(spacingNames) do pcall(spacingFns[name]) end
    return true
end
