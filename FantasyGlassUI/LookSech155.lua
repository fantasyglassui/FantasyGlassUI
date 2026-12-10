local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end
local function Fighting() return ns.Yes(InCombatLockdown and InCombatLockdown()) end

------------------------------------------------------------------------------------------
-- (15.5) Look, themes and Starcut, ideas 141 to 160 (group H). What lives elsewhere calls in here:
--   141, 160 theme gallery         /fgui themegallery: the website's gallery (ThemeGallery155Data.lua, contest
--                                  winners first) and the themes shared with you, each on a card, used in a click
--   145 Starcut on spells/talents   Spellbook.lua and Polish.lua call ns.StarcutGameSlot (starcutSpellsTalents)
--   146 Starcut edge styles         ns.StarcutCutLook (Skin.lua) takes the shape chosen (starcutEdge)
--   147 frosted glass               ns.GlassFrost (ThemeLooks.lua) lays a milky veil (glassFrosting)
--   149 the game's own faces        ns:ApplyTheme (Core.lua) takes one of them with "Game fonts" (gameFace)
--   150 bag slot skins              BagWindow.lua's slots ask ns.BagEdgeStyle / ns.BagFacetForce (bagSkin)
--   152 frames only                 /fgui framesonly or its key: everything but the frames fades out, until again
--   154 unit frame layouts          /fgui framelayout: sizes and designs together, with one step back
--   156 seasonal decorations        a holiday's charm on your frames and the minimap (seasonDecor, off)
--   157 color-blind themes          /fgui cbthemes: the themes that stay readable for each kind of color vision
-- Nothing here moves, shows or hides a protected frame; what would wait for the end of a fight says so.
------------------------------------------------------------------------------------------

------------------------------------------------------------------------------------------
-- 141, 160: the theme gallery. Three shelves: the contest winners and the website's gallery (written into the
-- add-on each release by tools/theme_gallery_lua.py), and the themes shared with you (a friend's /fgui send, or
-- a code you add with /fgui themegallery add <code>), kept for the account, newest first. A theme opens on a card
-- in its own colors; Use it saves it among your themes and wears it, Copy code gives its code for Discord.
------------------------------------------------------------------------------------------
ns.THEME_SHELF_MAX = 40
local function CleanName(s)
    s = type(s) == "string" and s:gsub("[|:%c]", "") or ""
    s = strtrim and strtrim(s) or s
    while #s > 24 do s = s:sub(1, -2) end
    return s
end
-- One shared theme as the shelf keeps it, from a decoded theme (a SUIT1! code's table), or nil.
function ns.ShelfEntry(data, code)
    if type(data) ~= "table" then return nil end
    local def = ns.CleanThemeDef and ns:CleanThemeDef(data) or nil
    if not def then return nil end
    local name = CleanName(data.name)
    if name == "" or name == "*" then name = "Shared" end
    return { name = name, by = CleanName(data.author), style = def.style, panel = def.panel, rim = def.rim, accent = def.accent,
             code = type(code) == "string" and code or (ns.ThemeCode and ns.ThemeCode({ name = name, panel = def.panel, rim = def.rim, accent = def.accent, style = def.style })) or nil }
end
local function SameTheme(a, b)
    if a.name ~= b.name or a.style ~= b.style then return false end
    for _, k in ipairs({ "panel", "rim", "accent" }) do
        for i = 1, 3 do if math.abs((a[k][i] or 0) - (b[k][i] or 0)) > 0.002 then return false end end
    end
    return true
end
-- The themes of a shared string (a theme or a theme pack) onto the shelf. Returns how many are new there.
function ns:ShelfTheme(text, now)
    if type(text) ~= "string" or Secret(text) or not ns.DecodeShared then return 0 end
    local kind, data = ns:DecodeShared(text)
    local list = {}
    if kind == "theme" then list[1] = ns.ShelfEntry(data, strtrim and strtrim(text) or text)
    elseif kind == "themepack" and type(data) == "table" and type(data.themes) == "table" then
        for i = 1, math.min(#data.themes, ns.THEME_SHELF_MAX) do list[#list + 1] = ns.ShelfEntry(data.themes[i]) end
    end
    if #list == 0 or type(ns.root) ~= "table" then return 0 end
    if type(ns.root.themeShelf) ~= "table" then ns.root.themeShelf = {} end
    local shelf, added = ns.root.themeShelf, 0
    for n = #list, 1, -1 do                                   -- (from the last: a pack keeps its order at the top)
        local e = list[n]
        local seen = false
        for _, g in ipairs(ns.THEME_GALLERY or {}) do if SameTheme(e, g) then seen = true end end
        for i = #shelf, 1, -1 do if type(shelf[i]) == "table" and SameTheme(e, shelf[i]) then table.remove(shelf, i) end end
        if not seen then
            e.at = tonumber(now) or (time and time()) or 0
            table.insert(shelf, 1, e)
            added = added + 1
        end
    end
    while #shelf > ns.THEME_SHELF_MAX do table.remove(shelf) end
    return added
end
-- A shared string that opens in the preview (a friend's /fgui send, the Look tab's Import) is kept on the shelf too.
do
    local preview = ns.PreviewShared
    if type(preview) == "function" then
        function ns:PreviewShared(text, ...)
            pcall(ns.ShelfTheme, ns, text)
            return preview(self, text, ...)
        end
    end
end
-- The gallery's lines, in order: { kind = "head", text } or { kind = "theme", entry, shelf = true|nil }.
function ns.ThemeGalleryRows(gallery, shelf)
    local rows, winners, others = {}, {}, {}
    for _, g in ipairs(type(gallery) == "table" and gallery or {}) do
        if type(g) == "table" and g.code then
            if type(g.contest) == "string" then winners[#winners + 1] = g else others[#others + 1] = g end
        end
    end
    table.sort(winners, function(a, b) return a.contest > b.contest end)
    local function Add(title, list, isShelf)
        if #list == 0 then return end
        rows[#rows + 1] = { kind = "head", text = title }
        for _, e in ipairs(list) do rows[#rows + 1] = { kind = "theme", entry = e, shelf = isShelf } end
    end
    Add("Contest winners", winners)
    Add("From the theme gallery", others)
    local mine = {}
    for _, e in ipairs(type(shelf) == "table" and shelf or {}) do if type(e) == "table" and e.code and type(e.panel) == "table" then mine[#mine + 1] = e end end
    Add("Shared with you", mine, true)
    return rows
end
local function Swatch(c, size)
    local r, g, b = math.floor((c[1] or 0) * 255 + 0.5), math.floor((c[2] or 0) * 255 + 0.5), math.floor((c[3] or 0) * 255 + 0.5)
    return format("|T%s:%d:%d:0:0:8:8:0:8:0:8:%d:%d:%d|t", ns.FLAT, size, size, r, g, b)
end
local FAMILY_WORD = { GLASS = "Glass", FANTASY = "Fantasy", CELESTIAL = "Celestial" }
-- The words a pale or dark panel wears (as Core.lua's ThemeFromDef works them out).
function ns.GalleryTextColor(panel)
    local p = type(panel) == "table" and panel or { 0, 0, 0 }
    if ((p[1] or 0) * 0.30 + (p[2] or 0) * 0.59 + (p[3] or 0) * 0.11) > 0.55 then return { 0.12, 0.10, 0.08 } end
    return { 0.93, 0.95, 0.98 }
end
local card
local function UseEntry(e)
    if Fighting() then ns:Print("Not during a fight."); return false end
    local ok, msg = ns:ImportTheme(e.code)
    if not ok then ns:Print(ns:Tr(tostring(msg))); return false end
    ns:Retheme()                                              -- (another family: it says a /reload finishes it)
    ns:Print("%s is on, and kept with your own themes.", tostring(msg))
    return true
end
ns.GalleryUse = UseEntry
local function ShowCard(e, anchor)
    if not card then
        card = CreateFrame("Frame", "FantasyGlassUIThemeCard", UIParent, ns.template)
        card:SetSize(280, 210)
        card:SetFrameStrata("DIALOG")
        card:SetClampedToScreen(true)
        card:EnableMouse(true)
        card:SetBackdrop(ns.BACKDROP)
        card.title = card:CreateFontString(nil, "OVERLAY"); ns:Font(card.title, 15, true)
        card.title:SetPoint("TOPLEFT", 14, -14); card.title:SetPoint("RIGHT", -34, 0); card.title:SetJustifyH("LEFT")
        card.by = card:CreateFontString(nil, "OVERLAY"); ns:Font(card.by, 11)
        card.by:SetPoint("TOPLEFT", card.title, "BOTTOMLEFT", 0, -4); card.by:SetPoint("RIGHT", -14, 0); card.by:SetJustifyH("LEFT")
        card.note = card:CreateFontString(nil, "OVERLAY"); ns:Font(card.note, 12)
        card.note:SetPoint("TOPLEFT", card.by, "BOTTOMLEFT", 0, -10); card.note:SetPoint("RIGHT", -14, 0); card.note:SetJustifyH("LEFT")
        if card.note.SetWordWrap then card.note:SetWordWrap(true) end
        card.trough = card:CreateTexture(nil, "ARTWORK"); card.trough:SetTexture(ns.FLAT)
        card.trough:SetPoint("TOPLEFT", card.note, "BOTTOMLEFT", 0, -12); card.trough:SetPoint("RIGHT", -14, 0); card.trough:SetHeight(12)
        card.fill = card:CreateTexture(nil, "ARTWORK", nil, 1); card.fill:SetTexture(ns.FLAT)
        card.fill:SetPoint("TOPLEFT", card.trough, "TOPLEFT", 1, -1); card.fill:SetPoint("BOTTOMLEFT", card.trough, "BOTTOMLEFT", 1, 1)
        card.fill:SetWidth(160)
        card.sample = card:CreateFontString(nil, "OVERLAY"); ns:Font(card.sample, 12)
        card.sample:SetPoint("TOPLEFT", card.trough, "BOTTOMLEFT", 0, -8)
        card.use = ns:CreateButton(card, ns:Tr("Use it"), 110, 24, function() if card.entry then UseEntry(card.entry) end end)
        card.use:SetPoint("BOTTOMLEFT", 14, 12)
        card.copy = ns:CreateButton(card, ns:Tr("Copy code"), 110, 24, function()
            if card.entry and ns.ShowCopyBox then ns:ShowCopyBox(card.entry.code, ns:Tr("The theme's code: paste it on Discord, or into Import on the Look tab.")) end
        end)
        card.copy:SetPoint("BOTTOMRIGHT", -14, 12)
        local close = ns:CreateButton(card, "X", 22, 20, function() card:Hide() end)
        close:SetPoint("TOPRIGHT", -8, -8)
        ns.GameInsert(UISpecialFrames, "UISpecialFrames", "FantasyGlassUIThemeCard")
    end
    card.entry = e
    -- the card wears the theme it shows: its panel, rim and accent, the words a panel like it takes
    local p, r, a = e.panel, e.rim, e.accent
    local tc = ns.GalleryTextColor(p)
    card:SetBackdropColor(p[1], p[2], p[3], 0.97)
    card:SetBackdropBorderColor(r[1], r[2], r[3], 1)
    card.title:SetText(e.name)
    card.title:SetTextColor(a[1], a[2], a[3])
    local by = (e.by and e.by ~= "") and format(ns:Tr("by %s"), e.by) or ""
    local fam = ns:Tr(FAMILY_WORD[e.style] or "Glass")
    if e.contest then by = by .. (by ~= "" and ", " or "") .. format(ns:Tr("Contest winner, %s"), e.contest) end
    card.by:SetText(fam .. (by ~= "" and (", " .. by) or ""))
    card.by:SetTextColor(tc[1], tc[2], tc[3], 0.75)
    card.note:SetText(e.note and e.note ~= "" and ns:Tr(e.note) or "")
    card.note:SetTextColor(tc[1], tc[2], tc[3])
    card.trough:SetVertexColor(r[1] * 0.35, r[2] * 0.35, r[3] * 0.35, 1)
    card.fill:SetVertexColor(a[1], a[2], a[3], 1)
    card.sample:SetText(ns:Tr("Words on this panel, and a bar in its accent."))
    card.sample:SetTextColor(tc[1], tc[2], tc[3], 0.85)
    card:ClearAllPoints()
    if anchor and anchor.GetRight then card:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 8, 0) else card:SetPoint("CENTER", 220, 60) end
    card:Show()
    return card
end
ns.GalleryCard = ShowCard
function ns:ThemeGalleryCommand(text)
    text = type(text) == "string" and text or ""
    local code = text:match("^%s*add%s+(.+)$")
    if code then
        local n = ns:ShelfTheme(code)
        if n > 0 then ns:Print(ns:TrN(n, "%d theme added to the gallery's shared shelf.", "%d themes added to the gallery's shared shelf."), n)
        else ns:Print("That isn't a theme code, or the gallery has it already.") end
    elseif text:match("^%s*clear%s*$") then
        if type(ns.root) == "table" then ns.root.themeShelf = nil end
        ns:Print("The shared shelf is empty again.")
    end
    local lines = {}
    local w
    for _, row in ipairs(ns.ThemeGalleryRows(ns.THEME_GALLERY, type(ns.root) == "table" and ns.root.themeShelf or nil)) do
        if row.kind == "head" then
            lines[#lines + 1] = { left = ns:Tr(row.text), tone = "@accent" }
        else
            local e = row.entry
            local right = e.contest and format(ns:Tr("Contest winner, %s"), e.contest) or ((e.by and e.by ~= "") and e.by or ns:Tr(FAMILY_WORD[e.style] or ""))
            lines[#lines + 1] = {
                left = Swatch(e.panel, 12) .. Swatch(e.rim, 12) .. Swatch(e.accent, 12) .. "  " .. e.name, right = right, indent = 6,
                click = function(button)
                    if button == "RightButton" then
                        if ns.ShowCopyBox then ns:ShowCopyBox(e.code, ns:Tr("The theme's code: paste it on Discord, or into Import on the Look tab.")) end
                    else ShowCard(e, w) end
                end,
                tip = { e.name, (e.note and e.note ~= "") and ns:Tr(e.note) or ns:Tr(FAMILY_WORD[e.style] or ""), ns:Tr("Click: see it on a card, then Use it. Right-click: copy its code for Discord.") },
            }
        end
    end
    w = ns:ShowList("ThemeGallery", "Theme gallery", lines, "Themes shared by players. /fgui themegallery add <code> keeps one a friend posted.", 420, 440)
    return w, lines
end

------------------------------------------------------------------------------------------
-- 145: Starcut on the spellbook's spells and the talent tree's talents (starcutSpellsTalents, off at first): each
-- icon cut like a gem, as the bag slots are. A talent's rim keeps its color for whether it can be taken. Only out of a
-- fight (made then; switched after it), and only a picture over the game's own button: its size and clicks unchanged.
------------------------------------------------------------------------------------------
function ns.StarcutGameSlotOn() return ns.db and ns.db.starcutSpellsTalents == true or false end
function ns.StarcutGameSlot(btn, icon, also, rimFrame)
    if type(btn) ~= "table" or not btn.CreateTexture or rawget(btn, "scGameSlot") then return false end
    if not ns.StarcutGameSlotOn() or Fighting() or not ns.StarcutFacet then return false end
    if type(icon) ~= "table" or not icon.AddMaskTexture then return false end
    btn.scGameSlot = true
    if rimFrame and not rawget(btn, "suiBorder") then btn.suiBorder = rimFrame end      -- (the square rim steps aside while the gem shows)
    ns:StarcutFacet(btn, { icon = icon, also = also, ownRim = true, game = true, anchor = icon })
    if ns.StarcutSlotRim then ns.StarcutSlotRim(btn, nil) end
    return true
end
function ns:ApplyStarcutSpellsTalents()
    if ns.ApplyFrameStyle then ns:ApplyFrameStyle() end
    return true
end

------------------------------------------------------------------------------------------
-- 146: Starcut edge styles (starcutEdge): the corners of windows and tooltips cut as the theme family has them
-- (THEME), or the same everywhere: bevelled (a straight cut across), rounded (a soft cut) or a sharp square notch.
-- The depth stays the family's and the window's; the notch is drawn from 12 pixels, below that it is bevelled.
------------------------------------------------------------------------------------------
ns.STARCUT_EDGES = { "THEME", "BEVEL", "ROUND", "NOTCH" }
local EDGE_SHAPE = { BEVEL = "chamfer", ROUND = "soft", NOTCH = "notch" }
function ns.StarcutEdgeShape(shape, depth, edge, kind)
    local want = EDGE_SHAPE[edge or ""]
    if not want then return shape, depth end
    if want == "notch" and (kind == "tip" or (tonumber(depth) or 0) < 12) then want = "chamfer" end
    return want, depth
end
do
    local look = ns.StarcutCutLook
    if type(look) == "function" then
        function ns.StarcutCutLook(style, kind, w, h, base)
            local shape, d = look(style, kind, w, h, base)
            return ns.StarcutEdgeShape(shape, d, ns.db and ns.db.starcutEdge, kind)
        end
    end
end
function ns:ApplyStarcutEdge()
    if ns.ApplyStarcutWindows then pcall(ns.ApplyStarcutWindows, ns) end
    return true
end

------------------------------------------------------------------------------------------
-- 147: frosted glass (glassFrosting, 0 to 100, 0 as it comes). The game cannot blur what lies behind a window, so
-- the pane is frosted instead: an even, milky veil in the theme's light across every Glass pane, up to 16%, over
-- the pane and under everything on it. With it the world behind reads as a soft haze, as through frosted glass.
------------------------------------------------------------------------------------------
local veils = setmetatable({}, { __mode = "k" })
function ns.GlassVeilAlpha(amount)
    amount = tonumber(amount) or 0
    if amount <= 0 then return 0 end
    return math.min(100, amount) / 100 * 0.16
end
local function PaintVeil(t)
    local a = ns.GlassVeilAlpha(ns.db and ns.db.glassFrosting)
    local on = a > 0 and ns.style == "GLASS"
    t:SetShown(on)
    if not on then return end
    local lt = ns.theme and ns.theme.light or { 1, 1, 1 }
    t:SetVertexColor(lt[1], lt[2], lt[3], a)
end
do
    local frost = ns.GlassFrost
    if type(frost) == "function" then
        function ns.GlassFrost(frame, side, ...)
            local made = frost(frame, side, ...)
            if type(frame) == "table" and frame.CreateTexture and not rawget(frame, "suiVeil") then
                local inset = tonumber(side) or 1
                local t = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
                t:SetTexture(ns.FLAT)
                t:SetPoint("TOPLEFT", inset, -1)
                t:SetPoint("BOTTOMRIGHT", -inset, 1)
                t.sui = true
                t.ignoreInLayout = true
                frame.suiVeil = t
                veils[t] = true
                PaintVeil(t)
            end
            return made
        end
    end
end
function ns:ApplyGlassFrosting()
    for t in pairs(veils) do pcall(PaintVeil, t) end
    return true
end
ns:OnTheme(function() ns:ApplyGlassFrosting() end)

------------------------------------------------------------------------------------------
-- 149: the game's own faces (gameFace). With the lettering "Game fonts", all the add-on's words may take one face
-- the game comes with: Friz Quadrata (its usual words), Arial Narrow (its chat), Morpheus (its quest titles) or Skurri
-- (its damage numbers). "AUTO" is as it was: Friz Quadrata with Morpheus headings. In the game's own language only
-- (a language chosen by hand keeps the usual faces), and Skurri only where its letters are Western.
------------------------------------------------------------------------------------------
ns.GAME_FACES = { "AUTO", "FRIZ", "ARIAL", "MORPHEUS", "SKURRI" }
local FACE_FILES = {
    FRIZ = { "Fonts\\FRIZQT__.TTF", ruRU = "Fonts\\FRIZQT___CYR.TTF" },
    ARIAL = { "Fonts\\ARIALN.TTF", ruRU = "Fonts\\ARIALN.TTF" },
    MORPHEUS = { "Fonts\\MORPHEUS.TTF", ruRU = "Fonts\\MORPHEUS_CYR.TTF" },
    SKURRI = { "Fonts\\SKURRI.TTF", ruRU = "Fonts\\SKURRI_CYR.TTF" },
}
local LATIN = { enUS = 1, enGB = 1, deDE = 1, frFR = 1, esES = 1, esMX = 1, itIT = 1, ptBR = 1, ptPT = 1 }
-- The file of game face `face` for `locale`, or nil (AUTO, or no such face for that language).
function ns.GameFaceFile(face, locale)
    local f = FACE_FILES[face or ""]
    if not f then return nil end
    if LATIN[locale or "enUS"] then return f[1] end
    return f[locale or ""]
end
-- The faces are read from disk while the add-on loads (a loading screen), so a later choice shows at once.
do
    local okL, loc = pcall(GetLocale)
    loc = okL and loc or "enUS"
    local holder = CreateFrame("Frame", nil, UIParent)
    holder:SetSize(1, 1); holder:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -200, 200); holder:SetAlpha(0)
    for _, face in ipairs(ns.GAME_FACES) do
        local file = ns.GameFaceFile(face, loc)
        if file then
            local fs = holder:CreateFontString(nil, "OVERLAY")
            if pcall(fs.SetFont, fs, file, 12, "") then fs:SetPoint("TOPLEFT"); fs:SetText("Aa") end
        end
    end
    ns.gameFaceHolder = holder
end
do
    local apply = ns.ApplyTheme
    if type(apply) == "function" then
        function ns:ApplyTheme(...)
            local r = apply(self, ...)
            local db = ns.db
            if type(db) ~= "table" or type(db.sharedFont) == "string" then return r end
            local style = (ns.ThemeFontStyle and ns.ThemeFontStyle()) or db.fontStyle
            if style ~= "CLASSIC" then return r end
            local okG, gameLocale = pcall(GetLocale)
            gameLocale = okG and gameLocale or "enUS"
            local chosen = ns.Language and ns:Language() or "auto"
            if chosen ~= "auto" and chosen ~= gameLocale then return r end
            local file = ns.GameFaceFile(db.gameFace, gameLocale)
            if file then ns.FONT, ns.TITLEFONT = file, file end
            return r
        end
    end
end

------------------------------------------------------------------------------------------
-- 150: bag slot skins (bagSkin), as the action buttons have theirs (barSkin): "AUTO" as the frame style has it
-- (Starcut's gem, or a plain square); "GEM" cut like a gem even with Classic frames; "GLASS" and "FANTASY" a square
-- slot with that family's edge (a line of light, or four studs). The add-on's own bag and bank windows.
------------------------------------------------------------------------------------------
ns.BAG_SKINS = { "AUTO", "GEM", "GLASS", "FANTASY" }
local bagSlots = setmetatable({}, { __mode = "k" })
function ns.BagEdgeStyle()
    local v = ns.db and ns.db.bagSkin
    if v == "GLASS" or v == "FANTASY" then return v end
    return "NONE"
end
function ns.BagFacetForce()
    local v = ns.db and ns.db.bagSkin
    if v == "GEM" then return true end
    if v == "GLASS" or v == "FANTASY" then return false end
    return nil
end
function ns.BagSkinSlot(b)
    if type(b) ~= "table" then return end
    b.suiEdgeStyle = ns.BagEdgeStyle
    bagSlots[b] = true
    if ns.BagEdgeStyle() ~= "NONE" and ns.IconEdge then pcall(ns.IconEdge, ns, b) end
end
function ns:ApplyBagSkin()
    if Fighting() then ns.bagSkinPending = true; return false end
    ns.bagSkinPending = nil
    for b in pairs(bagSlots) do if ns.IconEdge then pcall(ns.IconEdge, ns, b) end end
    if ns.ApplyThemeDetails then pcall(ns.ApplyThemeDetails, ns) end
    if ns.ApplyFrameStyle then pcall(ns.ApplyFrameStyle, ns) end
    return true
end

------------------------------------------------------------------------------------------
-- 152: frames only (/fgui framesonly, or its key). One press fades out everything but the frames: chat, the
-- minimap, the quest tracker, the action bars, buffs, the info bar and every other panel of ours; your own, target,
-- party and raid frames, your cast bar, class resource and the loss of control alert stay. Again to bring it all
-- back as it was. Only how see-through things are changes, so it works in a fight too, and your keys still work.
------------------------------------------------------------------------------------------
ns.FRAMES_ONLY_KEEP = { "^uf", "^raid$", "^playerCast$", "^classResource$", "^lossOfControl$" }
ns.FRAMES_ONLY_GAME = { "MinimapCluster", "Minimap", "ObjectiveTrackerFrame", "QuestWatchFrame", "WatchFrame", "BuffFrame", "DebuffFrame",
    "TemporaryEnchantFrame", "MainMenuBar", "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarLeft", "MultiBarRight",
    "MultiBar5", "MultiBar6", "MultiBar7", "StanceBar", "PetActionBar", "PossessActionBar", "MicroMenuContainer", "MicroButtonAndBagsBar",
    "BagsBar", "DurabilityFrame", "QuestTimerFrame", "GeneralDockManager", "ChatFrameMenuButton", "ChatFrameChannelButton", "QuickJoinToastButton",
    "UIWidgetTopCenterContainerFrame", "StatusTrackingBarManager", "MainStatusTrackingBarContainer" }
function ns.FramesOnlyKeeps(key)
    if type(key) ~= "string" then return false end
    for _, p in ipairs(ns.FRAMES_ONLY_KEEP) do if key:find(p) then return true end end
    return false
end
-- Every frame frames-only fades: our panels that are not frames, and the game's pieces by name.
function ns.FramesOnlyTargets()
    local out, seen = {}, {}
    local function Add(f)
        if type(f) == "table" and f.SetAlpha and not seen[f] and not (f.IsForbidden and f:IsForbidden()) then seen[f] = true; out[#out + 1] = f end
    end
    for _, m in ipairs(ns.movables or {}) do
        if not ns.FramesOnlyKeeps(m.key) then Add(m.frame) end
    end
    for _, name in ipairs(ns.FRAMES_ONLY_GAME) do Add(_G[name]) end
    local most = (Constants and Constants.ChatFrameConstants and Constants.ChatFrameConstants.MaxChatWindows) or 10
    for i = 1, most do
        for _, suffix in ipairs({ "", "Tab", "EditBox", "ButtonFrame" }) do Add(_G["ChatFrame" .. i .. suffix]) end
    end
    return out
end
local framesOnly
function ns:FramesOnly(on)
    if on == nil then on = not framesOnly end
    if on and not framesOnly then
        framesOnly = {}
        for _, f in ipairs(ns.FramesOnlyTargets()) do
            local ok, a = pcall(f.GetAlpha, f)
            framesOnly[f] = (ok and type(a) == "number" and not Secret(a)) and a or 1
            pcall(f.SetAlpha, f, 0)
        end
        ns:Print("Frames only: press the key again (or /fgui framesonly) to bring everything back.")
    elseif not on and framesOnly then
        local was = framesOnly
        framesOnly = nil
        for f, a in pairs(was) do pcall(f.SetAlpha, f, a) end
        ns:Print("Everything is back.")
    end
    return framesOnly ~= nil
end
function ns.FramesOnlyOn() return framesOnly ~= nil end
-- Other parts of the add-on fade their own panels in and out (bars on mouse-over, the info bar): while frames only
-- is on, a panel that came back is faded again, a few times a second.
do
    local f, t = CreateFrame("Frame"), 0
    f:SetScript("OnUpdate", function(_, elapsed)
        if not framesOnly then return end
        t = t + (elapsed or 0)
        if t < 0.2 then return end
        t = 0
        for frame in pairs(framesOnly) do
            local ok, a = pcall(frame.GetAlpha, frame)
            if ok and type(a) == "number" and not Secret(a) and a > 0.01 then pcall(frame.SetAlpha, frame, 0) end
        end
    end)
end

------------------------------------------------------------------------------------------
-- 154: unit frame layouts. Each sets the frame sizes (your frames, party, raid) and every frame's design (power bar,
-- portrait, text size, where the name and health sit) in one go. "Standard" is how the add-on comes. The sizes and
-- designs before the last one are kept, and /fgui framelayout back puts them back. Out of a fight only.
------------------------------------------------------------------------------------------
ns.FRAME_LAYOUTS = {
    { key = "STANDARD", name = "Standard", text = "How the add-on comes: portraits, a power bar, medium text.",
      size = { ufW = 240, ufH = 48, partyW = 180, partyH = 36, raidW = 78, raidH = 38 } },
    { key = "COMPACT", name = "Compact", text = "Smaller frames with a thin power bar and small text, for a busy screen.",
      size = { ufW = 200, ufH = 36, partyW = 150, partyH = 28, raidW = 64, raidH = 30 }, design = { power = 3, font = 11 } },
    { key = "LARGE", name = "Large", text = "Big frames and big text, easy to read at a glance.",
      size = { ufW = 290, ufH = 60, partyW = 210, partyH = 44, raidW = 92, raidH = 46 }, design = { power = 10, font = 14 } },
    { key = "BARS", name = "Bars only", text = "No portraits: long bars with the name on the left and health on the right.",
      size = { ufW = 260, ufH = 40, partyW = 190, partyH = 32, raidW = 80, raidH = 36 }, design = { portrait = "OFF", power = 6, font = 12, name = "LEFT", health = "RIGHT" } },
    { key = "HEALER", name = "Healer", text = "Your frames slim, party and raid frames wide and tall, where a healer looks.",
      size = { ufW = 220, ufH = 42, partyW = 210, partyH = 44, raidW = 96, raidH = 46 }, design = { font = 12 } },
}
ns.FRAME_LAYOUT_KEYS = {}
for _, l in ipairs(ns.FRAME_LAYOUTS) do ns.FRAME_LAYOUT_KEYS[#ns.FRAME_LAYOUT_KEYS + 1] = l.key end
local SIZE_KEYS = { "ufW", "ufH", "partyW", "partyH", "raidW", "raidH" }
local function LayoutDef(key)
    key = type(key) == "string" and key:upper() or ""
    for _, l in ipairs(ns.FRAME_LAYOUTS) do if l.key == key then return l end end
    return nil
end
local function DesignKeys()
    local out = {}
    for _, d in ipairs(ns.DESIGN_FRAMES or {}) do out[#out + 1] = d.key end
    if #out == 0 then out = { "Player", "Target", "TargetTarget", "Focus", "FocusTarget", "Pet" } end
    return out
end
local function CopyTable(t)
    if type(t) ~= "table" then return t end
    local c = {}
    for k, v in pairs(t) do c[k] = CopyTable(v) end
    return c
end
-- Puts layout `key` into `db` (sizes and designs), keeping what was there in db.frameLayoutBefore. Pure on db.
function ns.FrameLayoutInto(db, key)
    local l = LayoutDef(key)
    if not l or type(db) ~= "table" then return false end
    local before = { size = {}, design = CopyTable(type(db.ufDesign) == "table" and db.ufDesign or {}), layout = db.frameLayout }
    for _, k in ipairs(SIZE_KEYS) do before.size[k] = db[k] end
    db.frameLayoutBefore = before
    for _, k in ipairs(SIZE_KEYS) do db[k] = l.size[k] end
    if type(db.ufDesign) ~= "table" then db.ufDesign = {} end
    for _, fk in ipairs(DesignKeys()) do db.ufDesign[fk] = l.design and CopyTable(l.design) or nil end
    db.frameLayout = l.key
    return true
end
function ns.FrameLayoutBack(db)
    local b = type(db) == "table" and db.frameLayoutBefore
    if type(b) ~= "table" then return false end
    for _, k in ipairs(SIZE_KEYS) do if b.size and b.size[k] ~= nil then db[k] = b.size[k] end end
    db.ufDesign = CopyTable(type(b.design) == "table" and b.design or {})
    db.frameLayout = b.layout
    db.frameLayoutBefore = nil
    return true
end
-- The layout the frames wear now, or "CUSTOM" when a size or design was changed since.
function ns.FrameLayoutNow(db)
    db = db or ns.db
    local l = type(db) == "table" and LayoutDef(db.frameLayout)
    if not l then return "CUSTOM" end
    for _, k in ipairs(SIZE_KEYS) do if db[k] ~= l.size[k] then return "CUSTOM" end end
    return l.key
end
local function Redraw()
    if ns.ResizeUnitFrames then pcall(ns.ResizeUnitFrames, ns) end
    if ns.ResizeRaid then pcall(ns.ResizeRaid, ns) end
    if ns.ApplyFrameDesign then pcall(ns.ApplyFrameDesign, ns) end
end
function ns:ApplyFrameLayout(key)
    if Fighting() then
        if ns.AfterFight and ns:AfterFight("Unit frame layout", function() ns:ApplyFrameLayout(key) end) then return true end
        ns:Print("Not during a fight."); return false
    end
    if key == "BACK" then
        if not ns.FrameLayoutBack(ns.db) then ns:Print("No layout to go back from."); return false end
        Redraw(); ns:Print("Your frames are as they were before."); return true
    end
    local l = LayoutDef(key)
    if not l then ns:Print("Which layout? /fgui framelayout standard, compact, large, bars or healer."); return false end
    ns.FrameLayoutInto(ns.db, l.key)
    Redraw()
    ns:Print("Unit frame layout: %s. /fgui framelayout back puts your frames back.", ns:Tr(l.name))
    return true
end
function ns:FrameLayoutCommand(text)
    local word = type(text) == "string" and text:match("^%s*(%a+)") or nil
    if word then return ns:ApplyFrameLayout(word:upper()) end
    local lines = {}
    local now = ns.FrameLayoutNow()
    for _, l in ipairs(ns.FRAME_LAYOUTS) do
        lines[#lines + 1] = { left = ns:Tr(l.name), right = (now == l.key) and ns:Tr("worn now") or "", action = true,
                              click = function() ns:ApplyFrameLayout(l.key); ns:FrameLayoutCommand("") end, tip = { ns:Tr(l.name), ns:Tr(l.text) } }
        lines[#lines + 1] = { left = ns:Tr(l.text), tone = "dim", indent = 12, wrap = true }
    end
    if type(ns.db.frameLayoutBefore) == "table" then
        lines[#lines + 1] = { left = ns:Tr("Back to the frames before"), action = true, click = function() ns:ApplyFrameLayout("BACK"); ns:FrameLayoutCommand("") end }
    end
    return ns:ShowList("FrameLayouts", "Unit frame layouts", lines, "Sizes and designs for every frame at once. The frame designer changes one frame.", 420, 400)
end

------------------------------------------------------------------------------------------
-- 156: seasonal decorations (seasonDecor, off at first). On a holiday's days (ns.SEASONS: Winter Veil, Love is in
-- the Air, the Lunar Festival, Midsummer, Brewfest, Hallow's End) your frame, your target's and the minimap each wear
-- a small charm of it: a snowflake, a heart, a lantern, a flame, a stein, a pumpkin, from the gem art, with a dark edge
-- so it holds on a light theme. Whatever theme you wear; nothing moves; nothing shows on other days.
------------------------------------------------------------------------------------------
ns.SEASON_DECOR = {
    WINTERVEIL = { shape = "snow", color = { 0.82, 0.94, 1.00 } }, LOVE = { shape = "heart", color = { 1.00, 0.45, 0.66 } },
    LUNAR = { shape = "lantern", color = { 1.00, 0.36, 0.26 } }, MIDSUMMER = { shape = "flame", color = { 1.00, 0.62, 0.20 } },
    BREWFEST = { shape = "stein", color = { 1.00, 0.78, 0.30 } }, HALLOW = { shape = "pumpkin", color = { 1.00, 0.55, 0.10 } },
}
-- The decoration for a day: its { shape, color } and the holiday's key, or nil.
function ns.SeasonDecorFor(month, day)
    local season = ns.SeasonOn and month and ns.SeasonOn(month, day or 1)
    local d = season and ns.SEASON_DECOR[season]
    if d then return d, season end
    return nil
end
-- Where the charms sit: { frame name, point, x, y, size }. Your frame's outer top corner, your target's, the minimap's top.
ns.SEASON_DECOR_SPOTS = {
    { "FantasyGlassUI_Player", "TOPLEFT", 1, -1, 20 }, { "FantasyGlassUI_Target", "TOPRIGHT", -1, -1, 20 },
    { "Minimap", "TOP", 0, -1, 22 },
}
local charms = {}
local function Charm(host, spot)
    local c = { host = host }
    c.shade = host:CreateTexture(nil, "OVERLAY", nil, 6)
    c.gem = host:CreateTexture(nil, "OVERLAY", nil, 7)
    for _, t in ipairs({ c.shade, c.gem }) do t.sui = true; t.ignoreInLayout = true end
    c.gem:SetSize(spot[5], spot[5])
    c.gem:SetPoint("CENTER", host, spot[2], spot[3], spot[4])
    c.shade:SetSize(spot[5] + 3, spot[5] + 3)
    c.shade:SetPoint("CENTER", c.gem, "CENTER", 1, -1)
    return c
end
function ns:ApplySeasonDecor(month, day)
    if not month then
        local ok, m, d = pcall(function() return tonumber(date("%m")), tonumber(date("%d")) end)
        if ok then month, day = m, d end
    end
    local decor = ns.db and ns.db.seasonDecor and ns.SeasonDecorFor(month, day) or nil
    local shown = 0
    for _, spot in ipairs(ns.SEASON_DECOR_SPOTS) do
        local host = _G[spot[1]]
        local c = charms[spot[1]]
        if c and c.host ~= host then c = nil end                  -- (made again only if that frame was made again)
        if decor and not c and type(host) == "table" and host.CreateTexture and not Fighting() then
            c = Charm(host, spot); charms[spot[1]] = c
        end
        if c then
            if decor and ns.GemAtlas then
                local file, l, r, t, b = ns.GemAtlas(decor.shape)
                for _, tex in ipairs({ c.shade, c.gem }) do tex:SetTexture(file); tex:SetTexCoord(l, r, t, b) end
                c.shade:SetVertexColor(0, 0, 0, 0.7)
                c.gem:SetVertexColor(decor.color[1], decor.color[2], decor.color[3], 1)
                c.shade:Show(); c.gem:Show()
                shown = shown + 1
            else
                c.shade:Hide(); c.gem:Hide()
            end
        end
    end
    ns.seasonDecorShown = shown
    return shown
end
do
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_LOGIN")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", ns:Guard("Seasonal decorations", function(_, event)
        if event == "PLAYER_LOGIN" then
            ns:After(3, function() pcall(ns.ApplySeasonDecor, ns) end)
            if ns.Every then ns:Every(1800, "Seasonal decorations", function() pcall(ns.ApplySeasonDecor, ns) end) end   -- (a holiday starts or ends at midnight)
        elseif ns.db and ns.db.seasonDecor then
            pcall(ns.ApplySeasonDecor, ns)
        end
    end))
end

------------------------------------------------------------------------------------------
-- 157: color-blind themes. Each theme's colors seen as each common kind of color vision sees them (protanopia and
-- deuteranopia, the red-green kinds; tritanopia, blue-yellow; and no color at all), by the Machado, Oliveira and
-- Fernandes (2009) model at full strength. A theme passes for a kind when, seen that way, its accent still stands out
-- from the panel (3:1), its words still read (4.5:1), and its accent and rim still look apart. /fgui cbthemes lists
-- the themes of your family that pass for your color vision (the Accessibility page's choice), one click to wear.
------------------------------------------------------------------------------------------
local CVD = {
    protan = { { 0.152286, 1.052583, -0.204868 }, { 0.114503, 0.786281, 0.099216 }, { -0.003882, -0.048116, 1.051998 } },
    deutan = { { 0.367322, 0.860646, -0.227968 }, { 0.280085, 0.672501, 0.047413 }, { -0.011820, 0.042940, 0.968881 } },
    tritan = { { 1.255528, -0.076749, -0.178779 }, { -0.078411, 0.930809, 0.147602 }, { 0.004733, 0.691367, 0.303900 } },
}
ns.SIGHT_KINDS = { redgreen = { "protan", "deutan" }, blueyellow = { "tritan" }, none = { "mono" } }
local function Lin(c) return c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4 end
local function Gam(c) c = math.max(0, math.min(1, c)); return c <= 0.0031308 and c * 12.92 or 1.055 * c ^ (1 / 2.4) - 0.055 end
-- A color (0-1 sRGB) as `kind` sees it ("protan", "deutan", "tritan" or "mono").
function ns.SightSimulate(c, kind)
    local r, g, b = Lin(c[1] or 0), Lin(c[2] or 0), Lin(c[3] or 0)
    if kind == "mono" then
        local y = 0.2126 * r + 0.7152 * g + 0.0722 * b
        return { Gam(y), Gam(y), Gam(y) }
    end
    local m = CVD[kind]
    if not m then return { c[1] or 0, c[2] or 0, c[3] or 0 } end
    return { Gam(m[1][1] * r + m[1][2] * g + m[1][3] * b), Gam(m[2][1] * r + m[2][2] * g + m[2][3] * b), Gam(m[3][1] * r + m[3][2] * g + m[3][3] * b) }
end
local function Lum(c) return 0.2126 * Lin(c[1]) + 0.7152 * Lin(c[2]) + 0.0722 * Lin(c[3]) end
function ns.SightContrast(a, b)
    local x, y = Lum(a), Lum(b)
    if x < y then x, y = y, x end
    return (x + 0.05) / (y + 0.05)
end
local function Lab(c)
    local r, g, b = Lin(c[1]), Lin(c[2]), Lin(c[3])
    local X = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
    local Y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    local Z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
    local function f(t) return t > 0.008856 and t ^ (1 / 3) or (7.787 * t + 16 / 116) end
    return 116 * f(Y) - 16, 500 * (f(X) - f(Y)), 200 * (f(Y) - f(Z))
end
function ns.SightDistance(a, b)
    local l1, a1, b1 = Lab(a)
    local l2, a2, b2 = Lab(b)
    return math.sqrt((l1 - l2) ^ 2 + (a1 - a2) ^ 2 + (b1 - b2) ^ 2)
end
ns.SIGHT_LIMITS = { accent = 3, text = 4.5, apart = 12 }
-- Does a theme's set of colors { bg, text, border, accent } hold for one kind? true, or false and what fails.
function ns.SightHolds(cols, kind)
    local bg, tx, rim, ac = ns.SightSimulate(cols.bg, kind), ns.SightSimulate(cols.text, kind), ns.SightSimulate(cols.border, kind), ns.SightSimulate(cols.accent, kind)
    if ns.SightContrast(ac, bg) < ns.SIGHT_LIMITS.accent then return false, "accent" end
    if ns.SightContrast(tx, bg) < ns.SIGHT_LIMITS.text then return false, "text" end
    if ns.SightDistance(ac, rim) < ns.SIGHT_LIMITS.apart then return false, "apart" end
    return true
end
-- A built-in theme's colors, or nil (one whose accent depends on you: your class, your own color).
function ns.ThemeSightColors(key)
    local t = ns.themes and ns.themes[key]
    if type(t) ~= "table" or t.custom or type(t.bg) ~= "table" or type(t.border) ~= "table" then return nil end
    local ac = type(t.accent) == "string" and ns.accents and ns.accents[t.accent]
    if type(ac) ~= "table" then return nil end
    return { bg = t.bg, text = type(t.text) == "table" and t.text or { 0.93, 0.95, 0.98 }, border = t.border, accent = ac }
end
-- For color vision `vision` ("redgreen", "blueyellow" or "none"): true when the theme holds for every kind it covers.
function ns.ThemeSightOK(key, vision)
    local cols = ns.ThemeSightColors(key)
    if not cols then return nil end
    for _, kind in ipairs(ns.SIGHT_KINDS[vision or "redgreen"] or ns.SIGHT_KINDS.redgreen) do
        if not ns.SightHolds(cols, kind) then return false end
    end
    return true
end
function ns.SightSafeThemes(vision, family)
    local out = {}
    for _, key in ipairs(ns.themeOrder or {}) do
        local t = ns.themes[key]
        if t and not t.season and (not family or (t.style or "FANTASY") == family) and ns.ThemeSightOK(key, vision) then out[#out + 1] = key end
    end
    return out
end
local VISION_WORD = { redgreen = "red-green (protanopia and deuteranopia)", blueyellow = "blue-yellow (tritanopia)", none = "no color (shapes and brightness)" }
function ns:ColorBlindThemesCommand(text)
    local word = type(text) == "string" and text:lower():match("^%s*(%a+)") or nil
    local vision = (word and ns.SIGHT_KINDS[word]) and word or (ns.ColorVision and ns:ColorVision()) or "redgreen"
    local family = ns.style or "FANTASY"
    local keys = ns.SightSafeThemes(vision, family)
    local lines = { { left = format(ns:Tr("Checked for %s color vision."), ns:Tr(VISION_WORD[vision] or vision)), tone = "dim", wrap = true } }
    for _, key in ipairs(keys) do
        local t = ns.themes[key]
        local on = key == ns.db.theme
        lines[#lines + 1] = { left = Swatch(t.bg, 12) .. Swatch(t.border, 12) .. Swatch(ns.accents[t.accent], 12) .. "  " .. ns:ThemeName(key, "short"),
                              right = on and ns:Tr("worn now") or "", action = not on or nil,
                              click = function() if Fighting() then ns:Print("Not during a fight.") return end; ns:UseTheme(key); ns:ColorBlindThemesCommand(vision) end }
    end
    local note = format(ns:Tr("%d themes of your family stay readable. Also: /fgui cbthemes redgreen, blueyellow or none."), #keys)
    return ns:ShowList("ColorBlindThemes", "Color-blind themes", lines, note, 420, 440), keys
end

-- (15.5) A switch of this group changed on the Features page (ApplyInstant): what it shows, at once.
local spellsWas = false                                       -- (off as it comes: the first time on redraws)
function ns:ApplyLooks155()
    pcall(ns.ApplySeasonDecor, ns)
    local now = ns.StarcutGameSlotOn()
    if spellsWas ~= now then ns:ApplyStarcutSpellsTalents() end
    spellsWas = now
    return true
end
