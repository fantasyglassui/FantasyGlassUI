local _, ns = ...

-- Spellbook in our style: the parchment pages are removed, the book sits on one of our panels,
-- spell icons get our rims and the lettering is recolored so it reads on the dark background.
-- The book is the one inside PlayerSpellsFrame. The game rewrites text colors whenever a page turns, so while the book is
-- open the lettering is re-applied a few times a second.
------------------------------------------------------------------------------------------
-- (14.0, theme idea 153) The book in its family: behind the two pages, Fantasy shows a tome (the fold of
-- its spine, shaded on both sides, and pages a touch lighter than the cover), Celestial a star chart (one
-- of the theme's constellations on each page, faint chart lines, the fold as a meridian in the accent), and
-- Glass a fold of light. Only textures on the book, under the spells; a theme change repaints them, a change
-- of family shows the other set. No motion.
------------------------------------------------------------------------------------------
local LOOK_OF = { FANTASY = "tome", CELESTIAL = "chart", GLASS = "glass" }
function ns.SpellbookLook(style) return LOOK_OF[style or ns.style or "FANTASY"] or "tome" end
local covers = setmetatable({}, { __mode = "k" })
local function Flat(book, sub, file)
    local t = book:CreateTexture(nil, "BACKGROUND", nil, sub)
    t:SetTexture(file or ns.FLAT)
    t.sui = true
    return t
end
local function Shade(t, dir, r, g, b, a)                     -- dir: 1 darkens toward the right edge, -1 toward the left
    if t.SetGradient and CreateColor then
        local from, to = CreateColor(r, g, b, 0), CreateColor(r, g, b, a)
        if dir < 0 then from, to = to, from end
        t:SetGradient("HORIZONTAL", from, to)
    else
        t:SetVertexColor(r, g, b, a * 0.5)
    end
end
local function PaintCover(c)
    local th = ns.theme or {}
    local rim, lt, ac = th.rim or { 0, 0, 0 }, th.light or { 1, 1, 1 }, th.accent or { 1, 1, 1 }
    local pale = ns.IsPalePanel and ns.IsPalePanel(th.bg)
    local dark = pale and 0.22 or 0.45
    Shade(c.shadeL, 1, rim[1], rim[2], rim[3], dark)
    Shade(c.shadeR, -1, rim[1], rim[2], rim[3], dark)
    c.fold:SetVertexColor(rim[1], rim[2], rim[3], pale and 0.5 or 0.8)
    for _, pg in ipairs(c.pages) do pg:SetVertexColor(lt[1], lt[2], lt[3], pale and 0.08 or 0.04) end
    c.meridian:SetVertexColor(ac[1], ac[2], ac[3], 0.3)
    for _, st in ipairs(c.stars) do st:SetVertexColor(ac[1], ac[2], ac[3], 0.16); if ns.SetConstellation then ns.SetConstellation(st) end end
    for _, ln in ipairs(c.lines) do ln:SetVertexColor(lt[1], lt[2], lt[3], 0.05) end
    c.glint:SetVertexColor(lt[1], lt[2], lt[3], 0.22)
    local look = ns.SpellbookLook()
    c.look = look
    for _, t in ipairs({ c.shadeL, c.shadeR }) do t:SetShown(look ~= "chart") end
    c.fold:SetShown(look == "tome")
    for _, t in ipairs(c.pages) do t:SetShown(look == "tome") end
    c.meridian:SetShown(look == "chart")
    for _, t in ipairs(c.stars) do t:SetShown(look == "chart") end
    for _, t in ipairs(c.lines) do t:SetShown(look == "chart") end
    c.glint:SetShown(look == "glass")
end
function ns.SpellbookCover(book)
    if type(book) ~= "table" or not book.CreateTexture then return nil end
    local c = rawget(book, "suiCover")
    if c then return c end
    c = { pages = {}, stars = {}, lines = {} }
    c.shadeL = Flat(book, 1); c.shadeL:SetWidth(22)
    c.shadeL:SetPoint("TOPRIGHT", book, "TOP", 0, -24); c.shadeL:SetPoint("BOTTOMRIGHT", book, "BOTTOM", 0, 12)
    c.shadeR = Flat(book, 1); c.shadeR:SetWidth(22)
    c.shadeR:SetPoint("TOPLEFT", book, "TOP", 0, -24); c.shadeR:SetPoint("BOTTOMLEFT", book, "BOTTOM", 0, 12)
    c.fold = Flat(book, 2); c.fold:SetWidth(1)
    c.fold:SetPoint("TOP", book, "TOP", 0, -24); c.fold:SetPoint("BOTTOM", book, "BOTTOM", 0, 12)
    c.meridian = Flat(book, 2); c.meridian:SetWidth(1)
    c.meridian:SetPoint("TOP", book, "TOP", 0, -24); c.meridian:SetPoint("BOTTOM", book, "BOTTOM", 0, 12)
    c.glint = Flat(book, 2); c.glint:SetWidth(1)
    c.glint:SetPoint("TOP", book, "TOP", 0, -24); c.glint:SetPoint("BOTTOM", book, "BOTTOM", 0, 12)
    for i, side in ipairs({ "LEFT", "RIGHT" }) do
        local pg = Flat(book, 0)
        pg:SetPoint("TOP" .. side, book, "TOP" .. side, (i == 1) and 14 or -14, -28)
        pg:SetPoint("BOTTOM" .. side, book, "BOTTOM" .. side, (i == 1) and 14 or -14, 16)
        pg:SetPoint((i == 1) and "RIGHT" or "LEFT", book, "CENTER", (i == 1) and -6 or 6, 0)
        c.pages[i] = pg
        local st = Flat(book, 0, ns.MEDIA .. "constellations.tga")
        if st.SetBlendMode then st:SetBlendMode("ADD") end
        st:SetSize(200, 200)
        st:SetPoint("CENTER", book, (i == 1) and "LEFT" or "RIGHT", (i == 1) and 160 or -160, -10)
        c.stars[i] = st
    end
    local okH, h = pcall(book.GetHeight, book)
    h = (okH and type(h) == "number" and not ns:IsSecret(h) and h > 100) and h or 500
    for i = 1, 4 do                                             -- the chart's lines, across both pages
        local ln = Flat(book, 0); ln:SetHeight(1)
        local y = -24 - i * 0.2 * (h - 36)
        ln:SetPoint("TOPLEFT", book, "TOPLEFT", 14, y)
        ln:SetPoint("TOPRIGHT", book, "TOPRIGHT", -14, y)
        c.lines[i] = ln
    end
    book.suiCover = c
    covers[book] = c
    PaintCover(c)
    return c
end
ns:OnTheme(function() for _, c in pairs(covers) do pcall(PaintCover, c) end end)

ns:NewModule("spellbook", function()
    local th = ns.theme
    local LAYERS = { BACKGROUND = true, BORDER = true, ARTWORK = true }

    local function Color(fs, role)
        if type(fs) == "table" and fs.SetTextColor then fs:SetTextColor(ns:Role(role, nil, fs)) end      -- (14.0: the game book keeps pale words on a light theme)
    end
    local function Icon(btn, tex)
        if type(btn) ~= "table" or btn.suiSpell then return end
        btn.suiSpell = true
        if type(tex) == "table" and tex.SetTexCoord then tex:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
        pcall(ns.AddBorder, ns, btn, 0, 0, 0, 1)
    end
    local function Hide(o) if type(o) == "table" and o.SetAlpha then o:SetAlpha(0) end end

    -- Modern book -----------------------------------------------------------------------------------
    local function Modern()
        local host = _G.PlayerSpellsFrame
        local book = type(host) == "table" and host.SpellBookFrame
        if type(book) ~= "table" or not book.IsVisible or not book:IsVisible() then return end
        if not book.suiBook then
            book.suiBook = true
            for _, k in ipairs({ "BookBGLeft", "BookBGRight", "BookBGHalved", "BookCornerFlipbook", "Bookmark", "TopBar", "Background", "Bg" }) do
                Hide(book[k])
            end
            ns:StripArt(book, LAYERS)
            ns:SkinWindow(host)
            pcall(ns.AutoSkin, ns, book)
            pcall(ns.SpellbookCover, book)                           -- (14.0) a tome, a star chart or a fold of light
        end
        local paged = book.PagedSpellsFrame
        if type(paged) == "table" and paged.EnumerateFrames then
            local n = 0
            for _, item in paged:EnumerateFrames() do
                n = n + 1
                if n > 400 then break end                       -- never loop forever on an unexpected iterator
                if type(item) == "table" then
                    Color(item.Name, "text"); Color(item.SubName, "dim"); Color(item.RequiredLevel, "faint")
                    Color(item.Text, "text")                     -- section headers
                    local btn = item.Button
                    if type(btn) == "table" then
                        if not btn.suiSpell then
                            -- the ornate rim is two nine-slice child frames plus Border / shadow / sheen,
                            -- and the icon is cut round by a mask
                            ns.kit.HideNineSliceChildren(btn)
                            if type(btn.IconMask) == "table" and type(btn.Icon) == "table" and btn.Icon.RemoveMaskTexture then
                                pcall(btn.Icon.RemoveMaskTexture, btn.Icon, btn.IconMask)
                            end
                        end
                        Icon(btn, btn.Icon)
                        if ns.StarcutGameSlot then ns.StarcutGameSlot(btn, btn.Icon) end      -- (15.5, idea 145) cut like a gem, with its switch
                        Hide(btn.Border); Hide(btn.BorderShadow); Hide(btn.BorderSheen); Hide(item.Backplate)
                    elseif type(item.Text) == "table" and type(item.Border) == "table" then      -- a section heading
                        Hide(item.Border); Hide(item.Backplate)
                        if not item.suiSection then
                            -- The heading's frame is much taller than its words, which the game pins to the
                            -- top-left corner: a panel round it all leaves them squeezed in that corner. So
                            -- the words get room from the edge, and only a thin accent line runs under them.
                            item.suiSection = true
                            ns:Font(item.Text, 14, true)
                            item.Text:ClearAllPoints()
                            item.Text:SetPoint("BOTTOMLEFT", item, "BOTTOMLEFT", 8, 8)
                            local line = item:CreateTexture(nil, "BORDER")
                            line:SetHeight(1)
                            line:SetPoint("TOPLEFT", item.Text, "BOTTOMLEFT", -2, -3)
                            line:SetPoint("RIGHT", item, "RIGHT", -8, 0)
                            line:SetTexture(ns.FLAT)
                            line.sui = true
                            if line.SetGradient and CreateColor then
                                local a = ns.theme.accent
                                line:SetGradient("HORIZONTAL", CreateColor(a[1], a[2], a[3], 0.9), CreateColor(a[1], a[2], a[3], 0))
                            else
                                ns:Paint(line, "SetVertexColor", "@accent", 0.6)
                            end
                        end
                    end
                end
            end
        end
    end

    local acc = 0
    local poll = CreateFrame("Frame")
    poll:SetScript("OnUpdate", ns:Guard("Spellbook", function(_, e)
        acc = acc + e
        if acc < 0.25 then return end
        acc = 0
        pcall(Modern)
    end))
end)
