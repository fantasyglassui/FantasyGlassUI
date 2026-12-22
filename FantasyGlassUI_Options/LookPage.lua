-- Part of Fantasy Glass UI, kept in a second folder that the game loads only when it is needed (the
-- first time the options, the setup or the self-check is asked for). The main add-on shares its
-- table as the global FantasyGlassUI; everything here hangs off that.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end
local O = ns.optUI
local Header = function(...) return O.Header(...) end

-- Page: look (themes, accent, lettering, portraits, and making your own theme) -----------------------
local function PickColor(r, g, b, onChange)
    if type(ColorPickerFrame) ~= "table" then return false end
    local function apply()
        local nr, ng, nb = ColorPickerFrame:GetColorRGB()
        if type(nr) == "number" then onChange(nr, ng, nb) end
    end
    local function cancel() onChange(r, g, b) end
    if ColorPickerFrame.SetupColorPickerAndShow then
        ColorPickerFrame:SetupColorPickerAndShow({ r = r, g = g, b = b, hasOpacity = false, swatchFunc = apply, cancelFunc = cancel })
    elseif ColorPickerFrame.SetColorRGB then
        ColorPickerFrame.func, ColorPickerFrame.cancelFunc, ColorPickerFrame.hasOpacity = apply, cancel, false
        ColorPickerFrame:SetColorRGB(r, g, b)
        ColorPickerFrame:Show()
    else
        return false
    end
    return true
end

local BuildColors                                           -- (made further down; the Look tab holds it)
local function BuildLook(page)
    local th = ns.theme
    local Refresh                                            -- redraws every "which one is selected" mark
    local function Changed()
        if not ns:Retheme() then O.frame.note:Show() end
        Refresh()
    end
    local function Mark(btn, on)
        if on then ns:Paint(btn, "SetBackdropBorderColor", "@accent", 1) else ns:Paint(btn, "SetBackdropBorderColor", "@border", 1) end
        btn.picked = on
    end
    local function Choice(text, width, onClick)
        local b = ns:CreateButton(page, text, width, 24, onClick)
        b:HookScript("OnLeave", function(self) Mark(self, self.picked) end)
        return b
    end

    -- Themes (12.3): a family control, a grid of tiles for the family, and a preview column. A tile
    -- shows the theme's real panel colour, with its rim colour for the top edge and two bars (and
    -- three star dots for Celestial). Clicking a tile applies it; hover previews it. "Use this theme" applies a preview choice. The
    -- tile and the preview carry the theme's own colours, set straight on their textures: the
    -- window wears a look of its own, so a role would give them the look's colours instead. Only the
    -- chrome (names, the ring, the buttons) uses roles.
    -- (14.0: Favorites, shown once a theme is starred)
    local FAMILIES = { { "GLASS", "Glass" }, { "FANTASY", "Fantasy" }, { "CELESTIAL", "Celestial" }, { "LEGACY", "Legacy" }, { "FAVORITE", "Favorites" }, { "RECENT", "Recent" }, { "MOSTUSED", "Most used" }, { "FORCLASS", "Your class" }, { "SEASON", "Seasonal" }, { "MINE", "Your themes" }, { "HIDDEN", "Hidden" }, { "QUIZ", "Quiz" } }
    local FAMILY_LINE = {
        GLASS = "See-through panes with soft shadows and a bright top edge.",
        FANTASY = "Solid panels with a dark rim, a grain and corner ornaments.",
        CELESTIAL = "A night sky: a fine starfield, constellations and star points in the accent color.",
    }
    local function StyleFamily(t)
        return (t.style == "GLASS") and "GLASS" or (t.style == "CELESTIAL") and "CELESTIAL" or "FANTASY"
    end
    local function GroupOf(t)
        if ns.SignaturePickerGroup then return ns.SignaturePickerGroup(t) end
        if t.custom then return "MINE" end
        return StyleFamily(t)
    end
    local TOP, GRID_H = 72, 420                              -- the grid starts under the family control and the search row (14.0), and is this tall
                                                             -- (14.0: 420, so the preview column's Compare row, Back and Classic accent row and note fit above the section's foot)
    local HEAD_H = 22                                        -- (14.0) a color group's heading in the grid
    local PV_W, PV_MIN, GAP = 250, 180, 16                   -- the preview column (narrower in a narrow window), and the space between it and the grid
    local CELL_W, CELL_H, TILE_W = 98, 88, 90
    local picker = { cols = 4, width = 736, tiles = {}, list = {}, family = "GLASS", cell = { CELL_W, CELL_H }, query = "", heads = {} }
    page.themePicker = picker
    local Swatch, ShowSwatch = O.ThemeSwatch, O.ShowThemeSwatch     -- (Shared.lua: the setup uses the small kind too)
    page.ShowSwatch = ShowSwatch
    -- the section's two headings stay (the sections are cut from the page by them); the page itself
    -- has no use for the words
    Header(page, "Glass", 0, 0):Hide()
    Header(page, "Your themes", 0, -(TOP + GRID_H + 4)):Hide()

    local familyButtons = {}
    local grid, gsheet = ns:ScrollArea(page, CELL_W * 4, GRID_H)
    grid:SetPoint("TOPLEFT", 0, -TOP)
    picker.grid = grid
    local Place, Preview

    local function Pick(key)
        if not (key and ns.themes[key]) then return end
        picker.picked = key
        Place()
        Preview()
    end
    local function Apply(key)                                -- as clicking a theme did before (the reload note comes from Retheme)
        if not (key and ns.themes[key]) then return end      -- (a theme deleted since this tile was drawn)
        if ns:UseTheme(key) == false then O.frame.note:Show() end      -- (14.0: one way in, shared with /fgui theme)
        Refresh()
    end
    picker.Pick, picker.Apply = Pick, Apply
    -- (14.0) back to the theme in use before the last change; again, and it comes forward
    function picker.Back()
        local key, ok = ns:ThemeBack()
        if not key then return nil end
        if ok == false then O.frame.note:Show() end
        Refresh()
        return key
    end
    -- (14.0) star a theme or take the star off: the star in the preview, or a right-click on a tile
    function picker.Favorite(key)
        key = key or picker.picked
        if not (key and ns.themes[key]) then return end
        local on = ns:ToggleFavoriteTheme(key)
        picker.Draw()
        return on
    end
    function picker.Hover(key) picker.hover = key; if Preview then Preview() end end
    -- (14.0, idea 194) hide a theme from the picker (for the account), or show it again. Never the theme in use
    -- or a starred one; the Hidden group lists them, and /fgui theme still finds them.
    function picker.HideTheme(key)
        if not (key and ns.ToggleHiddenTheme) then return nil end
        local on, why = ns:ToggleHiddenTheme(key)
        if on == nil and why == "inuse" then ns:Print("The theme in use cannot be hidden.")
        elseif on == nil and why == "starred" then ns:Print("A starred theme cannot be hidden: take its star off first.")
        elseif on then ns:Print("%s is hidden from the picker. The Hidden group shows it again.", ns:ThemeName(key, "plain")) end
        if picker.picked == key and on then picker.picked = ns.db.theme or "SMOKE" end
        picker.Draw()
        return on
    end

    local function NewTile(i)
        local b = CreateFrame("Button", nil, gsheet)
        b:SetSize(TILE_W, CELL_H - 6)
        b.text = b:CreateFontString(nil, "OVERLAY")
        ns:Font(b.text, 12)
        b.text:SetPoint("TOP", b, "TOP", 0, -58)
        b.text:SetWidth(TILE_W)
        b.text:SetJustifyH("CENTER")
        if b.text.SetWordWrap then b.text:SetWordWrap(false) end
        Swatch(b, true)
        local ring = CreateFrame("Frame", nil, b, ns.template)       -- the picked tile: 2 px in the accent
        ring:SetPoint("TOPLEFT", b.swatch, "TOPLEFT", -4, 4)
        ring:SetPoint("BOTTOMRIGHT", b.swatch, "BOTTOMRIGHT", 4, -4)
        ring:SetBackdrop({ edgeFile = ns.FLAT, edgeSize = 2 })
        ns:Paint(ring, "SetBackdropBorderColor", "@accent", 1)
        ring:Hide()
        b.ring = ring
        local fav = CreateFrame("Frame", nil, b)                     -- (14.0) a favorite's small gold star, in the tile's corner
        fav:SetSize(14, 14)
        fav:SetPoint("CENTER", b.swatch, "TOPRIGHT", -2, -2)
        if fav.SetFrameLevel and b.swatch.GetFrameLevel then fav:SetFrameLevel((tonumber(b.swatch:GetFrameLevel()) or 1) + 2) end
        fav.star = fav:CreateTexture(nil, "OVERLAY")
        fav.star:SetTexture(ns.MEDIA .. "sparkle.tga")
        fav.star:SetAllPoints()
        fav.star:SetVertexColor(1, 0.82, 0.25, 1)
        fav:Hide()
        b.fav = fav
        -- (14.0, theme idea 250) the theme's emblem in the tile's lower left, in its accent
        b.emblem = b.swatch:CreateTexture(nil, "OVERLAY")
        b.emblem:SetSize(14, 14)
        b.emblem:SetPoint("CENTER", b.swatch, "TOPLEFT", 15, -41)
        b.suiClick = function(self, button)
            if not self.key then return end
            if button == "RightButton" and IsShiftKeyDown and IsShiftKeyDown() then picker.HideTheme(self.key)     -- (14.0, idea 194)
            elseif button == "RightButton" then picker.Favorite(self.key)
            else picker.picked, picker.hover = self.key, nil; Apply(self.key) end                -- (16.0.1) a click puts the theme on (it used to only preview it)
        end
        b:SetScript("OnClick", function(self) self:suiClick() end)
        b:HookScript("OnMouseUp", function(self, button)             -- (14.0) a right-click stars the theme, or takes the star off
            if button == "RightButton" then self:suiClick(button) end
        end)
        b:HookScript("OnClick", function() ns.UISound("IG_MAINMENU_OPTION") end)
        b:SetScript("OnEnter", function(self)
            local t = self.key and ns.themes[self.key]
            if not t then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(ns:ThemeName(self.key))
            if t.custom then GameTooltip:AddLine(ns:Tr("One of your own themes."), 0.6, 0.6, 0.6) end
            local story = nil
            if ns.ThemeAbout then story = select(2, ns.ThemeAbout(self.key)) end   -- (14.0, idea 249) its story line
            if story then GameTooltip:AddLine(story, 1, 1, 1, true) end
            if FAMILY_LINE[StyleFamily(t)] then GameTooltip:AddLine(ns:Tr(FAMILY_LINE[StyleFamily(t)]), 0.6, 0.6, 0.6, true) end
            if ns.ThemeNotesTip then ns.ThemeNotesTip(GameTooltip, self.key) end      -- (14.0: the theme's release notes)
            if ns.ThemeUseText and ns.ThemeUseText(self.key) then GameTooltip:AddLine(ns.ThemeUseText(self.key), 0.6, 0.6, 0.6) end   -- (14.0, idea 87: local only)
            if self.key == (ns.db.theme or "SMOKE") and ns.ThemeReasonTip then ns:ThemeReasonTip(GameTooltip) end   -- (14.0) why it is on
            GameTooltip:AddLine(ns:Tr("Right-click: add to your favorites, or take it off."), 0.6, 0.6, 0.6)
            if ns.IsThemeHidden and ns.IsThemeHidden(self.key) then GameTooltip:AddLine(ns:Tr("Shift-right-click: show it in the picker again."), 0.6, 0.6, 0.6)
            else GameTooltip:AddLine(ns:Tr("Shift-right-click: hide it from the picker."), 0.6, 0.6, 0.6) end
            GameTooltip:Show()
            picker.Hover(self.key)                           -- (14.0) the preview follows the mouse; leaving puts the picked one back
            if ns.TryOnTheme then ns:TryOnTheme(self.key) end   -- (15.0, idea 131) and, when chosen, your real interface too
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide(); picker.Hover(nil); if ns.TryOnTheme then ns:TryOnTheme(nil) end end)
        picker.tiles[i] = b
        return b
    end

    -- (14.0) By color: each hue group starts a row of its own, under a small heading
    local function Head(n)
        local h = picker.heads[n]
        if not h then
            h = gsheet:CreateFontString(nil, "OVERLAY")
            ns:Font(h, 12, true)
            h:SetJustifyH("LEFT")
            ns:Paint(h, "SetTextColor", "dim")
            picker.heads[n] = h
        end
        return h
    end
    -- the tiles in their cells, and the row the picked one is in
    Place = function()
        local cols = picker.cols
        local at
        local col, y, heads, hue = 0, 0, 0, nil
        for i, key in ipairs(picker.list) do
            local b = picker.tiles[i] or NewTile(i)
            b.key = key
            local group = picker.hues and picker.hues[i]
            if group and group ~= hue then
                hue = group
                if col > 0 then col, y = 0, y + CELL_H end
                heads = heads + 1
                local h = Head(heads)
                h:ClearAllPoints()
                h:SetPoint("TOPLEFT", gsheet, "TOPLEFT", 2, -(y + 4))
                h:SetText(ns:Tr(ns.hueNames[group] or (ns.moodNames and ns.moodNames[group]) or group))
                h:Show()
                y = y + HEAD_H
            end
            b.px, b.py = col * CELL_W, -y
            col = col + 1
            if col >= cols then col, y = 0, y + CELL_H end
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", gsheet, "TOPLEFT", b.px, b.py)
            b.text:SetText(ns:ThemeName(key, "short"))
            if key == (ns.db.theme or "SMOKE") then ns:Paint(b.text, "SetTextColor", "@accent") else ns:Paint(b.text, "SetTextColor", "text") end
            ShowSwatch(b.swatch, key)
            local ec = ns:ThemeColors(key)                   -- (14.0, idea 250)
            if ns.SetEmblem and ec then
                local art = ns.SignatureTexturePath(key, "star", "portraits")
                if art then
                    b.emblem:SetTexture(ns.MEDIA .. "starcut\\" .. art); b.emblem:SetTexCoord(0,1,0,1); b.emblemShape = nil
                else b.emblemShape = ns.SetEmblem(b.emblem, key) end
                b.emblem:SetVertexColor(ec.accent[1], ec.accent[2], ec.accent[3], 0.9)
            end
            b.picked = (key == picker.picked)
            b.ring:SetShown(key == picker.picked)
            b.fav:SetShown(ns:IsFavoriteTheme(key))
            if key == picker.picked then at = -b.py end
            b:Show()
        end
        if col > 0 then y = y + CELL_H end
        for i = #picker.list + 1, #picker.tiles do picker.tiles[i]:Hide() end
        for i = heads + 1, #picker.heads do picker.heads[i]:Hide() end
        picker.headCount = heads
        grid:SetContentHeight(math.max(1, y))
        -- a family just opened (or a search, or the grouping changed): start where the picked tile is
        local view = picker.family .. "|" .. (picker.query or "") .. "|" .. (picker.byColor and "c" or "") .. (picker.byMood and "m" or "") .. (picker.sort or "") .. (picker.shade or "")
        if at and picker.scrollTo ~= view then
            picker.scrollTo = view
            grid:ScrollToShow(at, CELL_H)
        end
    end
    -- 4 columns at the window's usual width, and one more for each 98 px it is made wider (the preview
    -- column keeps its 250); in a narrower card 3, at last 2, and the preview column takes what is left,
    -- down to 180. (8: the grid's scroll track, drawn right of the grid.)
    function picker.Layout(w)
        w = (type(w) == "number" and w > 0) and w or 736
        picker.width = w
        local cols = math.floor((w - PV_W - GAP - 8) / CELL_W)
        if cols < 4 then cols = math.floor((w - PV_MIN - GAP - 8) / CELL_W) end
        picker.cols = math.max(2, math.min(12, cols))
        picker.gridW = picker.cols * CELL_W
        picker.pvW = math.max(PV_MIN, math.min(PV_W, w - picker.gridW - GAP - 8))
        picker.previewX = w - picker.pvW
        grid:SetWidth(picker.gridW)
        if picker.LayFamilies then picker.LayFamilies() end
        if picker.LaySearch then picker.LaySearch() end      -- (14.0)
        if picker.SizePreview then picker.SizePreview(picker.pvW) end
        picker.pv:ClearAllPoints()
        picker.pv:SetPoint("TOPLEFT", page, "TOPLEFT", picker.previewX, -TOP)
        Place()
    end
    page:HookScript("OnSizeChanged", function(_, w) if picker.pv then picker.Layout(w) end end)
    page.FollowWidth = function(w) if picker.pv then picker.Layout(w) end end

    -- the family control
    local function ShowFamily(which)
        picker.family = which
        picker.moreFamilies = not ns.SignaturePrimaryGroup(which)
        if not picker.moreFamilies then picker.lastPrimaryFamily = which end
        if which == "QUIZ" and picker.QuizStart then picker.QuizStart() end      -- (14.0, idea 195: from the first question)
        picker.Search("")                                    -- (14.0: a family's button leaves the search; it draws)
    end
    for i, def in ipairs(FAMILIES) do
        local b = Choice(def[2], 110, function() ShowFamily(def[1]) end)
        b:SetPoint("TOPLEFT", (i - 1) * 116, 0)
        familyButtons[def[1]] = b
    end
    picker.familyButtons = familyButtons
    local more = Choice("More...", 100, function()
        if picker.moreFamilies and not ns.SignaturePrimaryGroup(picker.family) then
            local previous = picker.lastPrimaryFamily
            if previous == "FAVORITE" and not (type(ns.db.favoriteThemes) == "table" and #ns.db.favoriteThemes > 0) then previous = nil end
            ShowFamily(previous or "GLASS")
        else
            picker.moreFamilies = not picker.moreFamilies
            picker.LayFamilies()
        end
    end)
    picker.moreFamilyButton = more
    O.Tip(more, "More...", "Recent, most used, class, seasonal, custom, hidden and quiz collections.")
    O.Tip(familyButtons.QUIZ, "Find my theme", "Five short questions, then the three themes that suit your answers best, to try.")
    O.Tip(familyButtons.MOSTUSED, "Most used", "The themes you have worn longest. Counted on this computer only and never sent anywhere: there are no counts from other players. /fgui theme used clear forgets them.")
    O.Tip(familyButtons.HIDDEN, "Hidden", "The themes you hid with Shift-right-click. Shift-right-click one here to show it again.")
    -- (14.0) the buttons that show stand side by side, no gaps, and narrow together when the card is narrow
    local familyShown = { GLASS = true, FANTASY = true, CELESTIAL = true, LEGACY = true, FORCLASS = true, QUIZ = true }
    picker.familyShown = familyShown
    -- (14.0) A label longer than that share (another language, or all eleven groups shown) makes its button
    -- wider; when the row would then run past the card, every button gives way in proportion (O.RowWidths).
    function picker.LayFamilies()
        local shown, visible = {}, {}
        if picker.moreFamilies == nil then picker.moreFamilies = not ns.SignaturePrimaryGroup(picker.family) end
        for _, key in ipairs(ns.SignaturePickerNav(FAMILIES, familyShown, picker.moreFamilies)) do
            shown[#shown + 1] = familyButtons[key]; visible[key] = true
        end
        for _, def in ipairs(FAMILIES) do familyButtons[def[1]]:SetShown(visible[def[1]] == true) end
        more.text:SetText(ns:Tr(picker.moreFamilies and "Back" or "More..."))
        shown[#shown + 1] = more
        local n = #shown
        local room = picker.width or 736
        local bw = math.max(60, math.min(110, math.floor((room - (n - 1) * 6) / math.max(1, n))))
        local wants = {}
        for i, b in ipairs(shown) do wants[i] = math.max(bw, O.LabelWidth(b) + 16) end
        local widths = O.RowWidths(wants, room, 6, 30)
        local x = 0
        for i, b in ipairs(shown) do
            b:SetWidth(widths[i])
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", x, 0)
            x = x + widths[i] + 6
        end
        picker.familyWidth, picker.familyWidths, picker.familyRight = bw, widths, x - 6
    end

    -- (14.0) the second row: a search through every family, and the grouping by color
    local search = ns:CreateEditBox(page, 220, 24, "Search themes")
    search:SetPoint("TOPLEFT", 0, -34)
    picker.searchBox = search
    local settingBox
    -- Every theme (your own too) whose name, with its words in brackets, has all the typed words: in your
    -- language or in English. "" is no search: the family shows again.
    function picker.Matches(text)
        local words = {}
        for w in tostring(text or ""):lower():gmatch("%S+") do words[#words + 1] = w end
        local out = {}
        if #words == 0 then return out end
        for _, key in ipairs(ns.themeOrder) do
            local t = ns.themes[key]
            if t then
                local hay = ns:ThemeName(key):lower() .. "\n" .. tostring(t.name or ""):lower()
                    .. "\n" .. (ns.ThemeWords and ns:ThemeWords(key) or "")       -- (14.0: color, mood, light or dark, material, sky, holiday, your note)
                local about, story = nil, nil
                if ns.ThemeAbout then about, story = ns.ThemeAbout(key) end     -- (14.0, ideas 242 and 249)
                hay = hay .. "\n" .. tostring(about or ""):lower() .. "\n" .. tostring(story or ""):lower()
                if ns.THEME_WORDS and ns.THEME_WORDS[key] then hay = hay .. "\n" .. ns.THEME_WORDS[key]:lower() end
                local all = true
                for _, w in ipairs(words) do if not hay:find(w, 1, true) then all = false; break end end
                if all then out[#out + 1] = key end
            end
        end
        return out
    end
    function picker.Search(text, fromBox)
        text = type(text) == "string" and text or ""
        local q = strtrim(text):lower():gsub("%s+", " ")
        if not fromBox then                                  -- (asked for by a button or a test: the box says so too)
            settingBox = true
            search:SetText(q == "" and "" or text)
            settingBox = nil
        end
        picker.query = q
        picker.Draw()
        return picker.list
    end
    search:HookScript("OnTextChanged", function(self)
        if settingBox then return end
        local t = self:GetText()
        picker.Search(type(t) == "string" and t or "", true)
    end)
    search:HookScript("OnEscapePressed", function() picker.Search("") end)
    local byColor = Choice("By color", 100, function() picker.ByColor(not picker.byColor) end)
    byColor:SetPoint("LEFT", search, "RIGHT", 8, 0)
    O.Tip(byColor, "By color", "Groups the themes shown by the color of their accent: red, orange, gold, green, teal, blue, violet, pink, then the neutral ones.")
    picker.byColorButton = byColor
    function picker.ByColor(on)
        picker.byColor = on and true or false
        if picker.byColor then picker.byMood = false end
        picker.Draw()
    end
    -- (14.0, idea 18) By mood: bold, warm, cool, calm and dark, worked out from each theme's colors
    local byMood = Choice("By mood", 100, function() picker.ByMood(not picker.byMood) end)
    byMood:SetPoint("LEFT", byColor, "RIGHT", 6, 0)
    O.Tip(byMood, "By mood", "Groups the themes shown by their mood: bold, warm, cool, calm and dark.")
    picker.byMoodButton = byMood
    function picker.ByMood(on)
        picker.byMood = on and true or false
        if picker.byMood then picker.byColor = false end
        picker.Draw()
    end
    -- (14.0, ideas 209 and 208) the order (as they come, A to Z, newest first) and light or dark, each a
    -- button that steps on to its next choice
    local SORTS = { { "usual", "Usual order" }, { "name", "A to Z" }, { "new", "Newest first" } }
    local SHADES = { { "any", "Light and dark" }, { "dark", "Dark only" }, { "light", "Light only" } }
    local function Next(list, now)
        for i, def in ipairs(list) do if def[1] == now then return list[i % #list + 1][1] end end
        return list[2][1]
    end
    local function Label(list, now)
        for _, def in ipairs(list) do if def[1] == now then return def[2] end end
        return list[1][2]
    end
    local sortBtn = Choice("Usual order", 110, function() picker.Sort(Next(SORTS, picker.sort or "usual")) end)
    sortBtn:SetPoint("LEFT", byMood, "RIGHT", 6, 0)
    O.Tip(sortBtn, "Order", "Click for the next order: as they come, A to Z by name, or the newest themes first.")
    local shadeBtn = Choice("Light and dark", 120, function() picker.Shade(Next(SHADES, picker.shade or "any")) end)
    shadeBtn:SetPoint("LEFT", sortBtn, "RIGHT", 6, 0)
    O.Tip(shadeBtn, "Light or dark", "Click to show only the dark themes, only the light ones, or both. Your own theme turns light with Make lighter.")
    picker.sortButton, picker.shadeButton = sortBtn, shadeBtn
    -- (14.0) the search row in the card's width: each button as wide as the longest of its labels (at least as
    -- it was), the search box narrowing from 220 to 140 for them, then the buttons giving way in proportion
    function picker.LaySearch()
        local room = picker.width or 736
        local function Want(b, labels, least)
            local w = least
            for _, def in ipairs(labels) do w = math.max(w, O.TextWidth(b, ns:Tr(def[2]), 12) + 16) end
            return w
        end
        local buttons = { byColor, byMood, sortBtn, shadeBtn }
        local wants = { Want(byColor, { { 0, "By color" } }, 100), Want(byMood, { { 0, "By mood" } }, 100), Want(sortBtn, SORTS, 110), Want(shadeBtn, SHADES, 120) }
        local need = 18
        for _, w in ipairs(wants) do need = need + w end
        local sw = math.max(140, math.min(220, room - need - 8))
        local widths = O.RowWidths(wants, room - sw - 8, 6, 40)
        search:SetWidth(sw)
        local right = sw + 8
        for i, b in ipairs(buttons) do b:SetWidth(widths[i]); right = right + widths[i] + (i > 1 and 6 or 0) end
        picker.searchWidth, picker.searchRight = sw, right
        return right
    end
    function picker.Sort(how)
        picker.sort = (how == "name" or how == "new") and how or "usual"
        sortBtn.text:SetText(ns:Tr(Label(SORTS, picker.sort)))
        picker.Draw()
        return picker.list
    end
    function picker.Shade(which)
        picker.shade = (which == "dark" or which == "light") and which or "any"
        shadeBtn.text:SetText(ns:Tr(Label(SHADES, picker.shade)))
        picker.Draw()
        return picker.list
    end
    -- (14.5, idea 188) the last view comes back the first time the picker is shown (PolishFollowups.lua checks it);
    -- from then on each change of view is kept
    function picker.LoadView()
        local v = ns.PickerViewLoad and ns.PickerViewLoad(ns.db.pickerView)
        picker.viewLoaded = true
        if not v then return nil end
        if v.family then picker.family = v.family; picker.moreFamilies = not ns.SignaturePrimaryGroup(v.family) end
        picker.byColor, picker.byMood, picker.sort, picker.shade = v.byColor, v.byMood, v.sort, v.shade
        sortBtn.text:SetText(ns:Tr(Label(SORTS, picker.sort)))
        shadeBtn.text:SetText(ns:Tr(Label(SHADES, picker.shade)))
        return v
    end
    -- the list in hue groups (ns.hueOrder), each group in the order it came; and each tile's group
    local function ByHue(list)
        local buckets = {}
        for _, key in ipairs(list) do
            local hue = ns:ThemeHue(key)
            buckets[hue] = buckets[hue] or {}
            table.insert(buckets[hue], key)
        end
        local out, hues = {}, {}
        for _, hue in ipairs(ns.hueOrder) do
            for _, key in ipairs(buckets[hue] or {}) do out[#out + 1] = key; hues[#out] = hue end
        end
        return out, hues
    end
    local none = page:CreateFontString(nil, "OVERLAY")           -- (a search that finds nothing says so)
    ns:Font(none, 12)
    none:SetPoint("TOPLEFT", grid, "TOPLEFT", 4, -10)
    none:SetJustifyH("LEFT")
    ns:Paint(none, "SetTextColor", "faint")
    none:Hide()
    picker.none = none
    -- (14.0, idea 195) Find my theme: a short quiz over the grid, one question at a time; its answers rank the
    -- themes (ns.ThemeQuizRank: their colors, mood, family and material) and the best three show as tiles.
    local quiz = CreateFrame("Frame", nil, page)
    quiz:SetPoint("TOPLEFT", grid, "TOPLEFT", 0, 0)
    quiz:SetPoint("BOTTOMRIGHT", grid, "BOTTOMRIGHT", 0, 0)
    quiz:Hide()
    picker.quizFrame = quiz
    quiz.step = quiz:CreateFontString(nil, "OVERLAY")
    ns:Font(quiz.step, 11)
    ns:Paint(quiz.step, "SetTextColor", "dim")
    quiz.step:SetPoint("TOPLEFT", 8, -10)
    quiz.ask = quiz:CreateFontString(nil, "OVERLAY")
    ns:Font(quiz.ask, 14, true)
    ns:Paint(quiz.ask, "SetTextColor", "text")
    quiz.ask:SetPoint("TOPLEFT", 8, -30)
    quiz.ask:SetPoint("RIGHT", quiz, "RIGHT", -8, 0)
    quiz.ask:SetJustifyH("LEFT")
    quiz.buttons = {}
    for i = 1, 4 do
        local qb = ns:CreateButton(quiz, "", 260, 26, function(self) if picker.QuizAnswer then picker.QuizAnswer(self.value) end end)
        qb:SetPoint("TOPLEFT", 8, -66 - (i - 1) * 32)
        qb:SetPoint("RIGHT", quiz, "RIGHT", -8, 0)
        quiz.buttons[i] = qb
    end
    quiz.back = ns:CreateButton(quiz, "Back", 90, 22, function() if picker.QuizBack then picker.QuizBack() end end)
    quiz.back:SetPoint("TOPLEFT", 8, -66 - 4 * 32 - 8)
    function picker.QuizStart()
        picker.quiz = { step = 1, answers = {} }
    end
    function picker.QuizShow(on)
        quiz:SetShown(on and true or false)
        if not on then return end
        local q = picker.quiz or { step = 1, answers = {} }
        picker.quiz = q
        local def = ns.THEME_QUIZ and ns.THEME_QUIZ[q.step]
        if not def then quiz:Hide(); return end
        quiz.step:SetText(format(ns:Tr("Question %d of %d"), q.step, #ns.THEME_QUIZ))
        quiz.ask:SetText(ns:Tr(def.q))
        local n = 0
        for i, opt in ipairs(def) do
            local qb = quiz.buttons[i]
            if qb then qb.value = opt[1]; qb.text:SetText(ns:Tr(opt[2])); qb:Show(); n = i end
        end
        local either = quiz.buttons[n + 1]
        if either then either.value = false; either.text:SetText(ns:Tr("Either is fine")); either:Show(); n = n + 1 end
        for i = n + 1, #quiz.buttons do quiz.buttons[i]:Hide() end
        quiz.back:SetShown(q.step > 1)
    end
    -- an answer (false: either is fine); after the last one the best three are worked out and shown
    function picker.QuizAnswer(value)
        local q = picker.quiz
        if not q then picker.QuizStart(); q = picker.quiz end
        local def = ns.THEME_QUIZ and ns.THEME_QUIZ[q.step]
        if not def then return nil end
        q.answers[def.id] = value or nil
        q.step = q.step + 1
        if q.step > #ns.THEME_QUIZ then
            q.result = ns.ThemeQuizRank(q.answers, 3)
            if q.result[1] then picker.picked = q.result[1] end
            picker.scrollTo = nil
        end
        picker.Draw()
        return q.result
    end
    function picker.QuizBack()
        local q = picker.quiz
        if not (q and q.step > 1) then return end
        q.step = q.step - 1
        q.result = nil
        picker.Draw()
    end
    for _, key in ipairs(ns.themeOrder) do                   -- (a search for a theme's name lands on its family)
        local t = ns.themes[key]
        if t and not t.custom then
            local was = ns.indexingTab
            ns.indexingTab = "look"
            ns:IndexOption(t.name, familyButtons[GroupOf(t)])
            ns.indexingTab = was
        end
    end

    -- the preview column: a sample frame in the picked theme's colours, its name, its family's line, the two buttons
    local pv = CreateFrame("Frame", nil, page)
    pv:SetSize(PV_W, GRID_H)
    picker.pv = pv
    local sf = CreateFrame("Frame", nil, pv)
    sf:SetSize(PV_W, 104)
    sf:SetPoint("TOPLEFT", 0, 0)
    local function Tex(parent, layer, sub) local t = parent:CreateTexture(nil, layer, nil, sub); t:SetTexture(ns.FLAT); return t end
    local PaintSample                                        -- (14.0: below; the before/after split uses it too)
    local function BuildSample(host)                           -- (14.0: a function, so the before/after split can draw a second)
    local S = {}
    S.edge = Tex(host, "BACKGROUND", 0); S.edge:SetAllPoints()
    S.fill = Tex(host, "BACKGROUND", 1); S.fill:SetPoint("TOPLEFT", 2, -2); S.fill:SetPoint("BOTTOMRIGHT", -2, 2)
    S.surface = Tex(host, "BACKGROUND", 2)
    S.surface:SetAllPoints(S.fill); S.surface:Hide()
    S.gloss = Tex(host, "BORDER", 0); S.gloss:SetPoint("TOPLEFT", 2, -2); S.gloss:SetPoint("TOPRIGHT", -2, -2); S.gloss:SetHeight(1)
    S.portEdge = Tex(host, "ARTWORK", 0); S.portEdge:SetSize(42, 42); S.portEdge:SetPoint("TOPLEFT", 12, -12)
    S.port = Tex(host, "ARTWORK", 1); S.port:SetPoint("TOPLEFT", S.portEdge, "TOPLEFT", 1, -1); S.port:SetPoint("BOTTOMRIGHT", S.portEdge, "BOTTOMRIGHT", -1, 1)
    S.hpBack = Tex(host, "ARTWORK", 0); S.hpBack:SetSize(164, 12); S.hpBack:SetPoint("TOPLEFT", 64, -30)
    S.hp = Tex(host, "ARTWORK", 1); S.hp:SetSize(118, 12); S.hp:SetPoint("TOPLEFT", S.hpBack, "TOPLEFT", 0, 0)
    S.mpBack = Tex(host, "ARTWORK", 0); S.mpBack:SetSize(164, 8); S.mpBack:SetPoint("TOPLEFT", 64, -46)
    S.mp = Tex(host, "ARTWORK", 1); S.mp:SetSize(84, 8); S.mp:SetPoint("TOPLEFT", S.mpBack, "TOPLEFT", 0, 0)
    S.who = host:CreateFontString(nil, "OVERLAY"); ns:Font(S.who, 12, true); S.who:SetPoint("TOPLEFT", 64, -12)
    S.line = host:CreateFontString(nil, "OVERLAY"); ns:Font(S.line, 11); S.line:SetPoint("TOPLEFT", 12, -66)
    S.plateEdge = Tex(host, "ARTWORK", 0); S.plateEdge:SetSize(78, 22); S.plateEdge:SetPoint("BOTTOMLEFT", 12, 8)
    S.plate = Tex(host, "ARTWORK", 1); S.plate:SetPoint("TOPLEFT", S.plateEdge, "TOPLEFT", 1, -1); S.plate:SetPoint("BOTTOMRIGHT", S.plateEdge, "BOTTOMRIGHT", -1, 1)
    S.btn = host:CreateFontString(nil, "OVERLAY"); ns:Font(S.btn, 11); S.btn:SetPoint("CENTER", S.plateEdge, "CENTER")
    -- (14.0) a bag slot: an epic item's purple edge on the theme's plate, to see how quality colours sit on it
    S.slotEdge = Tex(host, "ARTWORK", 0); S.slotEdge:SetSize(22, 22); S.slotEdge:SetPoint("LEFT", S.plateEdge, "RIGHT", 10, 0)
    S.slot = Tex(host, "ARTWORK", 1); S.slot:SetPoint("TOPLEFT", S.slotEdge, "TOPLEFT", 2, -2); S.slot:SetPoint("BOTTOMRIGHT", S.slotEdge, "BOTTOMRIGHT", -2, 2)
    S.studs = {}
    for k, point in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
        local d = host:CreateTexture(nil, "OVERLAY")
        d:SetTexture(ns.MEDIA .. "dot.tga")
        d:SetSize(6, 6)
        d:SetPoint("CENTER", host, point, point:find("LEFT") and 6 or -6, point:find("TOP") and -6 or 6)
        S.studs[k] = d
    end
    -- (14.0, theme idea 84) your own portrait, and (79) the theme's emblem in the corner
    S.face = host:CreateTexture(nil, "ARTWORK", nil, 2)
    S.face:SetPoint("TOPLEFT", S.portEdge, "TOPLEFT", 3, -3); S.face:SetPoint("BOTTOMRIGHT", S.portEdge, "BOTTOMRIGHT", -3, 3)
    if SetPortraitTexture then pcall(SetPortraitTexture, S.face, "player") end
    S.emblem = host:CreateTexture(nil, "OVERLAY")
    S.emblem:SetSize(24, 24)
    S.emblem:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -12, 10)
    -- (14.0, Starcut idea 107) with the Starcut frames on, the portrait is a diamond in the theme's Starcut rim
    -- with its ring and the theme's gem on the top point, and the bars are cut to points, as the frames wear them
    local SCD = ns.MEDIA .. "starcut\\"
    local function Sc(file, sub, size)
        local x = host:CreateTexture(nil, "ARTWORK", nil, sub)
        x:SetTexture(SCD .. file)
        x:SetSize(size, size)
        x:SetPoint("CENTER", S.portEdge, "CENTER", 0, 0)
        x:Hide()
        return x
    end
    S.scEdge, S.scFill, S.scRing = Sc("diamond", 0, 46), Sc("diamond", 1, 42), Sc("ring", 3, 46)
    S.scGem = host:CreateTexture(nil, "OVERLAY")
    S.scGem:SetSize(11, 11)
    S.scGem:SetPoint("CENTER", S.scEdge, "TOP", 0, -1)
    S.scGem:Hide()
    if host.CreateMaskTexture and ns.StarcutMask then
        S.scFaceMask = ns.StarcutMask(host, "diamond", S.face, 0)
        S.scHpMask = ns.StarcutMask(host, "bar_mask", S.hpBack, 0)
        S.scMpMask = ns.StarcutMask(host, "bar_mask", S.mpBack, 0)
    end
    return S
    end
    local S = BuildSample(sf)
    picker.sample = S
    -- (14.0) the star: the picked theme is a favorite (gold) or not (faint, in the theme's text color)
    local star = CreateFrame("Button", nil, sf)
    star:SetSize(20, 20)
    star:SetPoint("TOPRIGHT", sf, "TOPRIGHT", -12, -8)
    star.icon = star:CreateTexture(nil, "OVERLAY")
    star.icon:SetTexture(ns.MEDIA .. "sparkle.tga")
    star.icon:SetAllPoints()
    star:SetScript("OnClick", function() picker.Favorite(picker.picked) end)
    star:HookScript("OnClick", function() ns.UISound("IG_MAINMENU_OPTION") end)
    O.Tip(star, "Favorite", "Click to add this theme to your favorites, or to take it off again. A right-click on a tile does the same.")
    picker.star = star

    local pvName = pv:CreateFontString(nil, "OVERLAY")
    ns:Font(pvName, 16, true)
    pvName:SetPoint("TOPLEFT", sf, "BOTTOMLEFT", 0, -12)
    pvName:SetWidth(PV_W)
    pvName:SetJustifyH("LEFT")
    if pvName.SetWordWrap then pvName:SetWordWrap(false) end      -- (one line: "In use now" sits under it)
    ns:Paint(pvName, "SetTextColor", "text")
    local pvNow = pv:CreateFontString(nil, "OVERLAY")
    ns:Font(pvNow, 12)
    pvNow:SetPoint("TOPLEFT", pvName, "BOTTOMLEFT", 0, -4)
    ns:Paint(pvNow, "SetTextColor", "faint")
    local pvDesc = pv:CreateFontString(nil, "OVERLAY")
    ns:Font(pvDesc, 12)
    pvDesc:SetPoint("TOPLEFT", sf, "BOTTOMLEFT", 0, -56)
    pvDesc:SetWidth(PV_W)
    pvDesc:SetJustifyH("LEFT")
    pvDesc:SetJustifyV("TOP")
    pvDesc:SetHeight(50)
    ns:Paint(pvDesc, "SetTextColor", "dim")
    picker.name, picker.desc, picker.now = pvName, pvDesc, pvNow
    -- (14.0) under the name of the theme in use: why it is on ("Wearing <theme> because: ..."), the whole
    -- answer on the mouse, and "Stop this" or "Go to that setting" beside it where one makes sense
    if pvNow.SetWordWrap then pvNow:SetWordWrap(false) end
    pvNow:SetJustifyH("LEFT")
    pvNow:SetWidth(PV_W)
    local why = ns:CreateButton(pv, "Stop this", 84, 18, function(self)
        local r = picker.reason
        if not r then return end
        if self.suiDoes == "stop" then
            ns:ThemeReasonStop()
            Refresh()
        elseif self.suiDoes == "setting" and r.setting and O.Open then
            O.Open(r.setting)
        end
    end)
    why:SetPoint("TOPRIGHT", pvName, "BOTTOMRIGHT", 0, -1)
    why:Hide()
    picker.whyButton = why
    local whyTip = CreateFrame("Frame", nil, pv)
    whyTip:SetPoint("TOPLEFT", pvNow, "TOPLEFT", 0, 2)
    whyTip:SetPoint("BOTTOMRIGHT", pvNow, "BOTTOMRIGHT", 0, -2)
    if whyTip.EnableMouse then whyTip:EnableMouse(true) end
    whyTip:SetScript("OnEnter", function(self)
        if not picker.reason then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(ns:Tr("Why this theme"))
        ns:ThemeReasonTip(GameTooltip, picker.reason)
        GameTooltip:Show()
    end)
    whyTip:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- (14.0) the button as wide as its label, but never more than 45% of the column, and the line the rest: at the
    -- narrowest column (180) a long reason is cut short with "..." (the whole of it is on the mouse, whyTip) and a
    -- long label is drawn smaller or cut, with the whole of it in its tooltip (CreateButton)
    function picker.LayWhy(pw)
        pw = tonumber(pw) or picker.pvW or PV_W
        local ww = 0
        if picker.reasonDoes then
            ww = math.max(56, math.min(O.LabelWidth(why) + 14, math.floor(pw * 0.45)))
            why:SetWidth(ww)
            ww = ww + 6
        end
        pvNow:SetWidth(math.max(40, pw - ww))
        picker.whyWidth, picker.nowWidth = ww, math.max(40, pw - ww)
        return ww
    end
    -- what the line and its button say: pure, so it can be looked at without the game
    function picker.ReasonRow(inUse)
        local r = inUse and ns.ThemeReason and ns:ThemeReason() or nil
        picker.reason = r
        local does = nil
        if r and r.stop then does = "stop"
        elseif r and r.setting and r.setting ~= "look:Themes" then does = "setting" end      -- (the Themes section is this page)
        picker.reasonDoes = does
        return r, does
    end

    -- (14.0, theme idea 85) before and after: with the mouse over the sample, the part left of the mouse
    -- shows the theme in use now and the part right of it the one being looked at; the mouse moves the seam.
    local clip = CreateFrame("Frame", nil, sf)
    clip:SetPoint("TOPLEFT", sf, "TOPLEFT", 0, 0)
    clip:SetPoint("BOTTOMLEFT", sf, "BOTTOMLEFT", 0, 0)
    clip:SetWidth(1)
    if clip.SetClipsChildren then clip:SetClipsChildren(true) end
    local bsf = CreateFrame("Frame", nil, clip)
    bsf:SetPoint("TOPLEFT", sf, "TOPLEFT", 0, 0)
    bsf:SetSize(PV_W, 104)
    picker.before = BuildSample(bsf)
    local seam = clip:CreateTexture(nil, "OVERLAY", nil, 7)
    seam:SetTexture(ns.FLAT)
    seam:SetWidth(2)
    seam:SetPoint("TOPRIGHT", clip, "TOPRIGHT", 0, 0)
    seam:SetPoint("BOTTOMRIGHT", clip, "BOTTOMRIGHT", 0, 0)
    seam:SetVertexColor(1, 1, 1, 0.85)
    clip:Hide()
    picker.clip = clip
    if star.SetFrameLevel and clip.GetFrameLevel then star:SetFrameLevel((tonumber(clip:GetFrameLevel()) or 1) + 5) end
    -- x: pixels from the sample's left edge, or nil to put the split away. True while it shows.
    function picker.SplitAt(x)
        local key, now = picker.shownKey, ns.db.theme or "SMOKE"
        if type(x) ~= "number" or not key or key == now or not ns.themes[now] then
            clip:Hide(); picker.splitShown = false
            return false
        end
        local okW, w = pcall(sf.GetWidth, sf)
        w = (okW and type(w) == "number" and w > 0) and w or PV_W
        clip:SetWidth(math.max(1, math.min(w, x)))
        bsf:SetWidth(w)
        clip:Show(); picker.splitShown = true
        return true
    end
    function picker.SplitPaint(key)
        picker.shownKey = key
        local now = ns.db.theme or "SMOKE"
        local c = ns:ThemeColors(now)
        if c then PaintSample(picker.before, c, now) end
        if key == now then picker.SplitAt(nil) end
    end
    if sf.EnableMouse then sf:EnableMouse(true) end
    sf:SetScript("OnEnter", function(self)
        self:SetScript("OnUpdate", function(f)
            local cx = GetCursorPosition()
            local scale, left = f:GetEffectiveScale(), f:GetLeft()
            if type(cx) ~= "number" or type(scale) ~= "number" or scale <= 0 or type(left) ~= "number" then return end
            picker.SplitAt(cx / scale - left)
        end)
        if picker.shownKey and picker.shownKey ~= (ns.db.theme or "SMOKE") then pvNow:SetText(ns:Tr("Left of the mouse: the theme you use now.")) end
        if ns.ThemeReasonTip then                                    -- (14.0) the theme in use, and why it is on
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(format(ns:Tr("In use now: %s"), ns:ThemeName(ns.db.theme or "SMOKE", "plain")))
            ns:ThemeReasonTip(GameTooltip)
            GameTooltip:Show()
        end
    end)
    sf:SetScript("OnLeave", function(self)
        GameTooltip:Hide()
        self:SetScript("OnUpdate", nil)
        picker.SplitAt(nil)
        Preview()
    end)

    local use = ns:CreateButton(pv, "Use this theme", PV_W, 30, function() Apply(picker.picked) end)
    use:SetPoint("TOPLEFT", sf, "BOTTOMLEFT", 0, -116)
    ns:Paint(use, "SetBackdropColor", "@accent", 1)          -- the accent fill: the one button here that is not a plain plate
    ns:Paint(use, "SetBackdropBorderColor", "@accent", 1)
    use:HookScript("OnEnter", function(self) self.wash:Hide() end)     -- (its label keeps its own colour: see UseLabel)
    use:HookScript("OnLeave", function(self) ns:Paint(self, "SetBackdropBorderColor", "@accent", 1) end)
    picker.use = use
    local own = ns:CreateButton(pv, "Make my own", PV_W, 28, function()
        if O.Open then O.Open("look:Your own theme") end
    end)
    own:SetPoint("TOPLEFT", use, "BOTTOMLEFT", 0, -8)
    picker.own = own
    -- (14.0) two small ways to look around: a theme like this one (any family), or any theme in this family
    local function Visit(key)
        local t = key and ns.themes[key]
        if not t then return end
        picker.family = GroupOf(t)
        picker.moreFamilies = not ns.SignaturePrimaryGroup(picker.family)
        picker.picked = key
        picker.scrollTo = nil
        picker.Search("")                                    -- (14.0: out of a search, into the theme's family; it draws)
    end
    picker.Visit = Visit
    local like = ns:CreateButton(pv, "More like this", math.floor((PV_W - 6) / 2), 24, function()
        if ns.SignatureTheme and ns.SignatureTheme(picker.picked) and picker.picked == ns.db.theme then
            if ns:CycleSignatureMode() then Refresh() end
        else Visit(ns:ThemeLike(picker.picked)) end
    end)
    like:SetPoint("TOPLEFT", own, "BOTTOMLEFT", 0, -8)
    function picker.Shuffle()
        local pool = {}
        for _, k in ipairs(picker.list) do if k ~= picker.picked then pool[#pool + 1] = k end end
        if #pool > 0 then Visit(pool[math.random(#pool)]) end
    end
    local shuffle = ns:CreateButton(pv, "Surprise me", math.floor((PV_W - 6) / 2), 24, function() picker.Shuffle() end)
    shuffle:SetPoint("LEFT", like, "RIGHT", 6, 0)
    picker.like, picker.shuffle = like, shuffle
    -- (14.0) "Back to <theme>": the theme in use before the last change, once there is one
    -- (14.0, idea 26) side by side: "Compare" keeps the theme picked now on the sample's right half, and the
    -- left half follows the tiles picked or pointed at after it; again, and the sample is whole again
    local cmpBtn = ns:CreateButton(pv, "Compare", PV_W, 24, function() picker.Compare() end)
    cmpBtn:SetPoint("TOPLEFT", like, "BOTTOMLEFT", 0, -8)
    O.Tip(cmpBtn, "Compare", "Keeps this theme on the right half of the sample, so the next one you pick or point at shows beside it. Click again to stop.")
    picker.compareButton = cmpBtn
    local cmp = CreateFrame("Frame", nil, sf)
    cmp:SetPoint("TOPRIGHT", sf, "TOPRIGHT", 0, 0)
    cmp:SetPoint("BOTTOMRIGHT", sf, "BOTTOMRIGHT", 0, 0)
    cmp:SetWidth(math.floor(PV_W / 2))
    if cmp.SetFrameLevel and sf.GetFrameLevel then cmp:SetFrameLevel((tonumber(sf:GetFrameLevel()) or 1) + 4) end
    if star.SetFrameLevel and cmp.GetFrameLevel then star:SetFrameLevel((tonumber(cmp:GetFrameLevel()) or 1) + 1) end
    local C = {}
    C.edge = Tex(cmp, "BACKGROUND", 0); C.edge:SetAllPoints()
    C.fill = Tex(cmp, "BACKGROUND", 1); C.fill:SetPoint("TOPLEFT", 0, -2); C.fill:SetPoint("BOTTOMRIGHT", -2, 2)
    C.split = Tex(cmp, "ARTWORK", 2); C.split:SetPoint("TOPLEFT", 0, 0); C.split:SetPoint("BOTTOMLEFT", 0, 0); C.split:SetWidth(2)
    C.who = cmp:CreateFontString(nil, "OVERLAY"); ns:Font(C.who, 12, true); C.who:SetPoint("TOPLEFT", 10, -12); C.who:SetJustifyH("LEFT")
    if C.who.SetWordWrap then C.who:SetWordWrap(false) end
    C.hpBack = Tex(cmp, "ARTWORK", 0); C.hpBack:SetHeight(12); C.hpBack:SetPoint("TOPLEFT", 10, -30)
    C.hp = Tex(cmp, "ARTWORK", 1); C.hp:SetHeight(12); C.hp:SetPoint("TOPLEFT", C.hpBack, "TOPLEFT", 0, 0)
    C.mpBack = Tex(cmp, "ARTWORK", 0); C.mpBack:SetHeight(8); C.mpBack:SetPoint("TOPLEFT", 10, -46)
    C.mp = Tex(cmp, "ARTWORK", 1); C.mp:SetHeight(8); C.mp:SetPoint("TOPLEFT", C.mpBack, "TOPLEFT", 0, 0)
    C.plateEdge = Tex(cmp, "ARTWORK", 0); C.plateEdge:SetSize(78, 22); C.plateEdge:SetPoint("BOTTOMLEFT", 10, 8)
    C.plate = Tex(cmp, "ARTWORK", 1); C.plate:SetPoint("TOPLEFT", C.plateEdge, "TOPLEFT", 1, -1); C.plate:SetPoint("BOTTOMRIGHT", C.plateEdge, "BOTTOMRIGHT", -1, 1)
    C.btn = cmp:CreateFontString(nil, "OVERLAY"); ns:Font(C.btn, 11); C.btn:SetPoint("CENTER", C.plateEdge, "CENTER")
    cmp:Hide()
    picker.compareSample = C
    function picker.Compare(key)
        if key == nil and picker.compare then picker.compare = nil
        else picker.compare = (key and ns.themes[key]) and key or picker.picked end
        cmpBtn.text:SetText(ns:Tr(picker.compare and "Stop comparing" or "Compare"))
        Preview()
        return picker.compare
    end
    local back = ns:CreateButton(pv, "", PV_W, 24, function() picker.Back() end)
    back:SetPoint("TOPLEFT", cmpBtn, "BOTTOMLEFT", 0, -8)    -- (picker.LayLower places it, and Classic accent beside it)
    back:Hide()
    picker.back = back
    -- (14.0, theme idea 97) a reworked favorite as it was: the accent it wore before 14.0 changed it
    local classic = ns:CreateButton(pv, "Classic accent", PV_W, 24, function()
        if picker.picked and ns:UseClassicTheme(picker.picked) == false then O.frame.note:Show() end
        Refresh()
    end)
    ns:ButtonTip(classic, "This theme with the accent it wore before 14.0 changed it.")
    classic:Hide()
    picker.classic = classic
    -- (14.0, theme idea 88) a note of your own on any theme; the search finds it
    local noteBox = ns:CreateEditBox(pv, PV_W, 22, "Your note on this theme")
    if noteBox.SetMaxLetters then noteBox:SetMaxLetters(80) end
    noteBox:HookScript("OnEditFocusLost", function(self)
        local text = self:GetText()
        if picker.noteKey and ns.SetThemeUserNote then ns.SetThemeUserNote(picker.noteKey, type(text) == "string" and text or "") end
    end)
    picker.noteBox = noteBox
    function picker.LayLower(pw)
        pw = tonumber(pw) or picker.pvW or PV_W
        local showB, showC = back:IsShown() and true or false, classic:IsShown() and true or false
        local half = math.floor((pw - 6) / 2)
        back:ClearAllPoints(); classic:ClearAllPoints()
        back:SetPoint("TOPLEFT", cmpBtn, "BOTTOMLEFT", 0, -8)        -- (14.0: under Compare, which is under More like this)
        back:SetWidth((showB and showC) and half or pw)
        if showB then classic:SetPoint("LEFT", back, "RIGHT", 6, 0) else classic:SetPoint("TOPLEFT", cmpBtn, "BOTTOMLEFT", 0, -8) end
        classic:SetWidth((showB and showC) and half or pw)
        noteBox:ClearAllPoints()
        noteBox:SetPoint("TOPLEFT", (showB and back) or (showC and classic) or cmpBtn, "BOTTOMLEFT", 0, -8)
        noteBox:SetWidth(pw)
    end
    -- the classic button and the note follow the picked theme
    function picker.SyncLower()
        local key = picker.picked
        local ca = key and ns.ClassicAccent and ns.ClassicAccent(key)
        classic:SetShown(ca ~= nil and not (key == ns.db.theme and ns.db.accent == ca))
        if key ~= picker.noteKey then
            if noteBox.HasFocus and ns.Yes(noteBox:HasFocus()) then noteBox:ClearFocus() end      -- (the old one is kept first)
            picker.noteKey = key
            noteBox:SetText((key and ns.ThemeUserNote and ns.ThemeUserNote(key)) or "")
        end
        picker.LayLower()
    end
    -- the column's width: the sample frame's bars and the lines and buttons under it follow it
    function picker.SizePreview(pw)
        pv:SetWidth(pw); sf:SetWidth(pw)
        pvName:SetWidth(pw); pvDesc:SetWidth(pw)
        use:SetWidth(pw); own:SetWidth(pw); back:SetWidth(pw); cmpBtn:SetWidth(pw)
        local half = math.floor(pw / 2)                          -- (14.0) the compared half and its bars
        cmp:SetWidth(half); C.who:SetWidth(half - 20)
        C.hpBack:SetWidth(half - 20); C.hp:SetWidth(math.floor((half - 20) * 0.72))
        C.mpBack:SetWidth(half - 20); C.mp:SetWidth(math.floor((half - 20) * 0.51))
        like:SetWidth(math.floor((pw - 6) / 2)); shuffle:SetWidth(math.floor((pw - 6) / 2))
        local bar = math.max(60, pw - 64 - 22)
        for _, X in ipairs({ S, picker.before }) do
            X.barW = bar
            X.hpBack:SetWidth(bar); X.hp:SetWidth(math.floor(bar * (picker.hpShare or 0.72)))
            X.mpBack:SetWidth(bar); X.mp:SetWidth(math.floor(bar * (picker.mpShare or 0.51)))
        end
        if picker.LayLower then picker.LayLower(pw) end
        if picker.LayWhy then picker.LayWhy(pw) end
    end

    -- (14.0, theme idea 84) your own health and mana, as they are now, in the sample's bars
    local function Share(cur, top)
        local ok, v, m = pcall(function() return cur("player"), top("player") end)
        if ok and type(v) == "number" and type(m) == "number" and not ns:IsSecret(v) and not ns:IsSecret(m) and m > 0 then
            return math.max(0.05, math.min(1, v / m))
        end
    end
    function picker.OwnBars()
        picker.hpShare = (UnitHealth and UnitHealthMax and Share(UnitHealth, UnitHealthMax)) or 0.72
        picker.mpShare = (UnitPower and UnitPowerMax and Share(UnitPower, UnitPowerMax)) or 0.51
        return picker.hpShare, picker.mpShare
    end
    local function V(x, col, a) x:SetVertexColor(col[1], col[2], col[3], a or 1) end
    PaintSample = function(X, c, key)
        local a2 = (ns.Accent2Color and ns.Accent2Color(key, ns.themes[key] and ns.themes[key].accent, c.accent)) or c.accent
        V(X.edge, c.border); V(X.fill, c.bg); V(X.portEdge, c.border); V(X.port, c.plate)
        V(X.hpBack, c.border, 0.55); V(X.hp, c.accent); V(X.mpBack, c.border, 0.55); V(X.mp, a2, 0.85)      -- (14.0: the accent's partner)
        V(X.plateEdge, c.border); V(X.plate, c.plate)
        local faceted = ns.StarcutOn() and ns.StarcutPart("starcutButtons")
        local forced = ns.BagFacetForce and ns.BagFacetForce()
        if forced ~= nil then faceted = forced end
        local slotArt
        if faceted then
            local design = (ns.StarcutComponentOverride and ns.StarcutComponentOverride("buttons"))
                or (ns.SignatureArtDesign and ns.SignatureArtDesign(key,"buttons"))
                or ns.StarcutDesignNow()
            slotArt = (ns.SignatureTexturePath and ns.SignatureTexturePath(key,"slot_ring","buttons"))
                or ns.StarcutArt("facet_ring","facet_ring",design,"buttons",key)
        end
        X.slotEdge:SetTexture(slotArt and (ns.MEDIA .. "starcut\\" .. slotArt) or ns.FLAT)
        X.slot:SetTexture(faceted and (ns.MEDIA .. "starcut\\facet") or ns.FLAT)
        X.slotEdge:SetVertexColor(0.64, 0.21, 0.93, 1); V(X.slot, c.plate)
        local role = c.style == "GLASS" and "pane" or c.style == "FANTASY" and "panel" or "sky_feature"
        local asset = ns.SignatureTexturePath and ns.SignatureTexturePath(key, role, "windows")
        if asset and X.surface then
            X.surface:SetTexture(ns.MEDIA .. "starcut\\" .. asset)
            X.surface:ClearAllPoints()
            if c.style == "CELESTIAL" then
                X.surface:SetPoint("TOPRIGHT", X.fill, "TOPRIGHT", 0, 0)
                X.surface:SetSize(100, 100)
            else
                X.surface:SetAllPoints(X.fill)
            end
            X.surface:SetTexCoord(0, 1, 0, 1)
            local tint = c.style == "FANTASY" and c.border or c.style == "CELESTIAL" and c.accent or {1,1,1}
            V(X.surface, tint, c.style == "FANTASY" and 0.18 or c.style == "CELESTIAL" and 0.28 or 0.80)
            X.surface:Show()
        elseif X.surface then X.surface:Hide() end
        X.gloss:SetVertexColor(1, 1, 1, c.style == "GLASS" and 0.5 or 0)
        local corner = c.style == "FANTASY" and ns.SignatureTexturePath and ns.SignatureTexturePath(key, "corner", "windows")
        for i, d in ipairs(X.studs) do
            if corner then
                d:SetTexture(ns.MEDIA .. "starcut\\" .. corner)
                d:SetSize(14, 14)
                local x, y = i % 2 == 0, i > 2
                d:SetTexCoord(x and 1 or 0, x and 0 or 1, y and 1 or 0, y and 0 or 1)
            else
                d:SetTexture(ns.MEDIA .. "dot.tga")
                d:SetSize(6, 6); d:SetTexCoord(0, 1, 0, 1)
            end
            if c.style == "CELESTIAL" then V(d, c.accent) else V(d, c.border) end
            d:SetShown(c.style ~= "GLASS")
        end
        X.who:SetText((UnitName and UnitName("player")) or "")
        X.who:SetTextColor(c.accent[1], c.accent[2], c.accent[3])
        X.line:SetText(ns:Tr("Unit frames, bags and quests"))
        X.line:SetTextColor(c.text[1], c.text[2], c.text[3])
        X.btn:SetText(ns:Tr("Button"))
        X.btn:SetTextColor(c.btn[1], c.btn[2], c.btn[3])
        if ns.SetEmblem then ns.SetEmblem(X.emblem, key); V(X.emblem, c.accent, 0.85) end
        picker.StarcutSample(X, c, key)
        local bar = X.barW or 164
        X.hp:SetWidth(math.max(1, math.floor(bar * (picker.hpShare or 0.72))))
        X.mp:SetWidth(math.max(1, math.floor(bar * (picker.mpShare or 0.51))))
    end
    picker.PaintSample = PaintSample
    -- (14.0, Starcut idea 107) the sample in the Starcut look or the classic box, as the frames are now
    function picker.StarcutSample(X, c, key)
        local on = (ns.StarcutFrames and ns.StarcutFrames("player")) and true or false      -- (your own frame's switch)
        X.scOn = on
        X.portEdge:SetShown(not on); X.port:SetShown(not on)
        for _, t in ipairs({ X.scEdge, X.scFill, X.scRing, X.scGem }) do t:SetShown(on) end
        if ns.StarcutMasked then
            ns.StarcutMasked(X.face, X.scFaceMask, on)
            ns.StarcutMasked(X.hpBack, X.scHpMask, on); ns.StarcutMasked(X.hp, X.scHpMask, on)
            ns.StarcutMasked(X.mpBack, X.scMpMask, on); ns.StarcutMasked(X.mp, X.scMpMask, on)
        end
        if not on then return false end
        local r, g, b = nil, nil, nil
        if ns.StarcutRimColor then r, g, b = ns.StarcutRimColor(key) end
        if type(r) ~= "number" then r, g, b = c.border[1], c.border[2], c.border[3] end
        X.scRim = { r, g, b }
        if ns.StarcutArt and ns.SignatureArtDesign then
            local design = (ns.StarcutComponentOverride and ns.StarcutComponentOverride("portraits")) or ns.SignatureArtDesign(key, "portraits") or ns.StarcutDesignNow()
            X.scRing:SetTexture(ns.MEDIA .. "starcut\\" .. ns.StarcutArt("ring", "ring", design, "portraits", key))
        end
        X.scEdge:SetVertexColor(r, g, b, 1)
        X.scFill:SetVertexColor(c.plate[1], c.plate[2], c.plate[3], 1)
        X.scRing:SetVertexColor(r, g, b, 0.9)
        local shape = nil
        if ns.GemArt then local _; _, shape = ns.GemArt(key) end
        local art = ns.SignatureTexturePath and ns.SignatureTexturePath(key, "star", "portraits")
        if art then
            X.scGem:SetTexture(ns.MEDIA .. "starcut\\" .. art)
            X.scGem:SetTexCoord(0, 1, 0, 1)
            X.scGemShape = nil
        else
            if ns.GemOnto then ns.GemOnto(X.scGem, shape) end
            X.scGemShape = shape
        end
        X.scGem:SetVertexColor(c.accent[1], c.accent[2], c.accent[3], 1)
        return true
    end
    Preview = function()
        local key = (picker.hover and ns.themes[picker.hover]) and picker.hover or picker.picked
        local c = key and ns:ThemeColors(key)
        if not c then return end
        local t = ns.themes[key]
        picker.OwnBars()
        PaintSample(S, c, key)
        if picker.SyncLower then picker.SyncLower() end
        if picker.SplitPaint then picker.SplitPaint(key) end
        local fam = StyleFamily(t)
        local label
        for _, def in ipairs(FAMILIES) do if def[1] == fam then label = def[2] end end
        picker.nameText = ns:Tr(label) .. ": " .. ns:ThemeName(key, "short")
        -- (14.0) the theme's own few words first, then its story line (ideas 242 and 249), or its family's line
        local note, story = ns:ThemeName(key):match("%((.-)%)%s*$"), nil
        if ns.ThemeAbout then note, story = ns.ThemeAbout(key) end
        local sig = ns.SignatureTheme and ns.SignatureTheme(key)
        if sig then
            note, story = nil, ns:Tr(sig.description)
        end
        local editing = sig and key == ns.db.theme
        local modeLabels = {MINIMAL="Minimal",BALANCED="Balanced",ORNATE="Ornate",MANUAL="Manual"}
        if picker.like and picker.like.text then
            picker.like.text:SetText(editing and (ns:Tr("Art") .. ": " .. ns:Tr(modeLabels[ns.SignatureMode()])) or ns:Tr("More like this"))
        end
        picker.storyText = story
        picker.descText = (note and (note:sub(1, 1):upper() .. note:sub(2) .. ". ") or "") .. (story or ns:Tr(FAMILY_LINE[fam]))
        pvName:SetText(picker.nameText)
        pvDesc:SetText(picker.descText)
        S.panel, S.rim, S.key = c.bg, c.border, key
        local inUse = key == (ns.db.theme or "SMOKE")
        local own = inUse and ns.CharTheme and ns:CharTheme()                -- (14.0, idea 45) kept for this character
        pvNow:SetText(inUse and ns:Tr(own and "In use now, this character's own" or "In use now") or "")
        -- The button is needed for quiz/comparison preview choices, not the already-applied tile.
        if use.SetEnabled then use:SetEnabled(picker.picked ~= (ns.db.theme or "SMOKE")) end
        local r, does = picker.ReasonRow(inUse)                              -- (14.0) why it is on
        if r then pvNow:SetText(r.line) end
        local why = picker.whyButton
        why.suiDoes = does
        if does then why.text:SetText(ns:Tr(does == "stop" and "Stop this" or "Go to that setting")) end
        why:SetShown(does ~= nil)
        picker.LayWhy()
        -- (14.0, idea 26) the compared theme on the right half
        local other = picker.compare and ns:ThemeColors(picker.compare)
        if other then
            local o = other
            V(C.edge, o.border); V(C.fill, o.bg); V(C.split, c.border)
            V(C.hpBack, o.border, 0.55); V(C.hp, o.accent); V(C.mpBack, o.border, 0.55); V(C.mp, (ns.Accent2Color and ns.Accent2Color(picker.compare, ns.themes[picker.compare].accent, o.accent)) or o.accent, 0.85)
            V(C.plateEdge, o.border); V(C.plate, o.plate)
            C.who:SetText(ns:ThemeName(picker.compare, "short"))
            C.who:SetTextColor(o.accent[1], o.accent[2], o.accent[3])
            C.btn:SetText(ns:Tr("Button"))
            C.btn:SetTextColor(o.btn[1], o.btn[2], o.btn[3])
        end
        cmp:SetShown(other ~= nil)
        S.line:SetShown(not other); S.slotEdge:SetShown(not other); S.slot:SetShown(not other)
        picker.comparing = other and picker.compare or nil
        picker.starOn = ns:IsFavoriteTheme(picker.picked)
        if picker.starOn then star.icon:SetVertexColor(1, 0.82, 0.25, 1) else star.icon:SetVertexColor(c.text[1], c.text[2], c.text[3], 0.35) end
        picker.UseLabel()
    end
    picker.Preview = Preview
    -- "Use this theme" sits on the accent: its label is dark on a light accent and white on a dark one.
    -- The colour is its own (no remembered role puts the button colour back over it), and it is worked
    -- out again after every theme or accent change, wherever that change was made.
    function picker.UseLabel()
        local a = ns.theme and ns.theme.accent
        if type(a) ~= "table" then return end
        local light = (a[1] * 0.299 + a[2] * 0.587 + a[3] * 0.114) > 0.55
        use.suiTextColor = light and { 0.07, 0.08, 0.1 } or { 1, 1, 1 }
        ns:Unpaint(use.text, "SetTextColor")
        use.text:SetTextColor(use.suiTextColor[1], use.suiTextColor[2], use.suiTextColor[3])
    end
    ns:OnTheme(picker.UseLabel)

    -- everything that changes with the family, the theme in use or the colours
    function picker.Draw()
        local mine = {}
        local recent, seasonal, favorite = {}, {}, {}
        local hidden = ns.HiddenThemeList and ns.HiddenThemeList() or {}           -- (14.0, ideas 194, 87 and 195)
        local used = ns.MostUsedThemes and ns.MostUsedThemes(8) or {}
        local lists = { GLASS = {}, FANTASY = {}, CELESTIAL = {}, LEGACY = {}, MINE = mine, RECENT = recent, SEASON = seasonal, FAVORITE = favorite,
                        FORCLASS = ns.ClassThemes and ns.ClassThemes() or {},       -- (14.0, idea 20) suggested for your class
                        HIDDEN = hidden, MOSTUSED = used, QUIZ = (picker.quiz and picker.quiz.result) or {} }
        for _, key in ipairs(ns.themeOrder) do
            local t = ns.themes[key]
            if t then table.insert(lists[GroupOf(t)], key) end
            if t and t.season then seasonal[#seasonal + 1] = key end        -- (14.0) holiday themes: in their family and here
        end
        for _, key in ipairs(type(ns.db.recentThemes) == "table" and ns.db.recentThemes or {}) do
            if ns.themes[key] then recent[#recent + 1] = key end
        end
        for _, key in ipairs(type(ns.db.favoriteThemes) == "table" and ns.db.favoriteThemes or {}) do     -- (14.0)
            if ns.themes[key] then favorite[#favorite + 1] = key end
        end
        if picker.family == "MINE" and #mine == 0 then picker.family = "GLASS" end
        if picker.family == "RECENT" and #recent == 0 then picker.family = "GLASS" end
        if picker.family == "FAVORITE" and #favorite == 0 then picker.family = "GLASS" end
        if (picker.family == "HIDDEN" and #hidden == 0) or (picker.family == "MOSTUSED" and #used == 0) then picker.family = "GLASS" end
        local query = picker.query or ""                     -- (14.0) a search looks through every family; none is marked meanwhile
        familyShown.MINE, familyShown.RECENT, familyShown.FAVORITE, familyShown.SEASON = #mine > 0, #recent > 0, #favorite > 0, true
        familyShown.HIDDEN, familyShown.MOSTUSED = #hidden > 0, #used > 0
        for _, def in ipairs(FAMILIES) do
            local b = familyButtons[def[1]]
            Mark(b, query == "" and def[1] == picker.family)
            if def[1] == "MINE" or def[1] == "RECENT" or def[1] == "FAVORITE" or def[1] == "HIDDEN" or def[1] == "MOSTUSED" then b:SetShown(familyShown[def[1]]) end
        end
        picker.LayFamilies()
        local list = (query ~= "") and picker.Matches(query) or lists[picker.family]
        -- (14.0, ideas 208 and 209) light or dark, then the order
        if ns.LeaveOutHidden and (query ~= "" or picker.family ~= "HIDDEN") then list = ns.LeaveOutHidden(list) end    -- (14.0, idea 194)
        if ns.FilterThemeShade then list = ns.FilterThemeShade(list, picker.shade) end
        if ns.SortThemes then list = ns.SortThemes(list, picker.sort) end
        picker.hues = nil
        local quizzing = query == "" and picker.family == "QUIZ"         -- (14.0, idea 195) the quiz's best three keep their order
        if quizzing then
            if picker.quiz and picker.quiz.result then list = picker.quiz.result else list = {} end
            picker.hues = {}
            for i = 1, #list do picker.hues[i] = "Your best three" end
        elseif picker.byColor then list, picker.hues = ByHue(list)          -- (14.0)
        elseif picker.byMood and ns.ByMood then list, picker.hues = ns.ByMood(list) end
        -- (14.5, idea 190) a retired theme's name finds its twin first, under a heading that says so
        if query ~= "" and ns.RetiredTwins then
            local twins = ns.RetiredTwins(query)
            if #twins > 0 then
                local out, groups, seen = {}, {}, {}
                for _, tw in ipairs(twins) do
                    if not seen[tw.new] then
                        seen[tw.new] = true
                        out[#out + 1] = tw.new
                        groups[#out] = format(ns:Tr("%s was retired in 14.0. Its near twin:"), ns:Tr(tw.name))
                    end
                end
                for i, key in ipairs(list) do
                    if not seen[key] then out[#out + 1] = key; groups[#out] = (picker.hues and picker.hues[i]) or ns:Tr("Also found") end
                end
                list, picker.hues = out, groups
                picker.retiredFound = twins
            else
                picker.retiredFound = nil
            end
        else
            picker.retiredFound = nil
        end
        picker.list = list
        if picker.viewLoaded and ns.PickerViewSave then ns.db.pickerView = ns.PickerViewSave(picker) end     -- (14.5, idea 188)
        if picker.QuizShow then picker.QuizShow(quizzing and not (picker.quiz and picker.quiz.result)) end
        Mark(byColor, picker.byColor)
        Mark(byMood, picker.byMood)
        local shaded = (picker.shade == "dark" or picker.shade == "light")
        if query ~= "" and #list == 0 then none:SetText(format(ns:Tr("No theme matches \"%s\"."), query))
        elseif shaded and #list == 0 then      -- (14.0) the built-in themes are all dark for now
            none:SetText(ns:Tr(picker.shade == "light" and "No light theme here yet. Make my own, then Make lighter, makes one." or "No dark theme here."))
        else none:SetText("") end
        picker.noneShown = ((query ~= "" or shaded) and #list == 0)
        none:SetShown(picker.noneShown)
        local before = ns:ThemeBefore()
        if before then back.text:SetText(format(ns:Tr("Back to %s"), ns:ThemeName(before, "short"))) end
        back:SetShown(before ~= nil)
        picker.backKey = before
        if not (picker.picked and ns.themes[picker.picked]) then picker.picked = ns.db.theme or "SMOKE" end
        local picked = ns.SignatureVisiblePick(list, picker.picked)
        if picked ~= picker.picked then picker.picked, picker.hover = picked, nil end
        Place()
        Preview()
    end
    -- the theme in use shows: its family, its tile ringed, its name in the preview. Only when that
    -- theme has changed: a page laid out again (the window resized, a switch flipped) keeps the tile
    -- being previewed, its family and where the grid was scrolled to.
    function picker.Sync()
        local now = ns.db.theme or "SMOKE"
        if picker.synced == now and picker.picked and ns.themes[picker.picked] then
            picker.Draw()
            return
        end
        local first = not picker.viewLoaded
        picker.synced = now
        local t = ns.themes[now]
        picker.picked = now
        if t then picker.family = GroupOf(t) end
        picker.moreFamilies = not ns.SignaturePrimaryGroup(picker.family)
        if first and picker.LoadView then picker.LoadView() end      -- (14.5, idea 188: the view from last time)
        if ns.SignaturePrimaryGroup(picker.family) then picker.lastPrimaryFamily = picker.family end
        picker.scrollTo = nil
        local retired = ns.retiredShowTwin and ns.RETIRED_THEME_NAMES and ns.RETIRED_THEME_NAMES[ns.retiredShowTwin]
        if retired then                                      -- (14.5, idea 190) after the chat line: the twin, under the old name
            ns.retiredShowTwin = nil
            picker.Search(ns:Tr(retired))
            return
        end
        picker.Draw()
    end
    picker.Layout(type(page.GetWidth) == "function" and page:GetWidth() or 736)

    local Y = -(TOP + GRID_H + 28)                           -- under the themes

    -- accent
    Header(page, "Accent", 0, Y, { nav = "Accent and style" })       -- (accent, lettering, menu and bars, your own theme and theme by place: one section)
    local swatches = {}
    for i, key in ipairs(ns.accentOrder) do
        local sw = CreateFrame("Button", nil, page, ns.template)
        sw:SetSize(24, 20)
        sw:SetPoint("TOPLEFT", 90 + ((i - 1) % 16) * 29, Y - 1 - math.floor((i - 1) / 16) * 24)   -- two rows of sixteen
        sw:SetBackdrop(ns.BACKDROP)
        local r, g, b = ns:AccentColor(key)
        sw:SetBackdropColor(r, g, b, 1)
        sw:SetScript("OnClick", function() ns.db.accent = key; Changed() end)
        sw:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(ns:AccentName(key))
            GameTooltip:Show()
        end)
        sw:SetScript("OnLeave", function() GameTooltip:Hide() end)
        swatches[key] = sw
    end
    Y = Y - 24 * (math.ceil(#ns.accentOrder / 16) - 1)       -- (room for the second row of accents)

    -- lettering, portraits, the game's micro menu
    Header(page, "Lettering", 0, Y - 34, { sub = true })
    local fontButtons = {}
    for i, key in ipairs(ns.fontOrder) do
        local style = ns.fontStyles[key]
        local b = Choice(style.name, 124, function() ns:ChooseLettering(key); Changed() end)
        b:SetPoint("TOPLEFT", 90 + ((i - 1) % 5) * 129, Y - 34 - math.floor((i - 1) / 5) * 28)
        local face = ns.LetteringFaceFor and ns.LetteringFaceFor(style.title or style.body)       -- (16.0.1) each button in its own lettering
        if face and b.text then rawset(b.text, "suiFixedFont", face); ns:Font(b.text, 12) end
        b:HookScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(ns:Tr(style.name))
            GameTooltip:AddLine(ns:Tr(style.face), 1, 1, 1)
            if not style.wide and (style.body or style.title) then
                GameTooltip:AddLine(ns:Tr("Western European letters only; other languages use the game's fonts."), 0.6, 0.6, 0.6, true)
            end
            GameTooltip:Show()
        end)
        b:HookScript("OnLeave", function() GameTooltip:Hide() end)
        fontButtons[key] = b
    end
    page.fontButtons = fontButtons
    Y = Y - 28 * (math.ceil(#ns.fontOrder / 5) - 1)          -- (one row of lettering is allowed for below; this is the rest)
    -- (16.0.1) This window keeps its own lettering so it always fits; a sample shows the one your interface now uses.
    local sampleTitle = page:CreateFontString(nil, "OVERLAY")
    sampleTitle:SetPoint("TOPLEFT", 90, Y - 66)
    ns:Paint(sampleTitle, "SetTextColor", "text")
    local sampleBody = page:CreateFontString(nil, "OVERLAY")
    sampleBody:SetPoint("LEFT", sampleTitle, "RIGHT", 14, 0)
    ns:Paint(sampleBody, "SetTextColor", "dim")
    function page.LetteringSample()
        local st = ns.fontStyles[(ns.ThemeFontStyle and ns.ThemeFontStyle()) or ns.db.fontStyle or "GLASS"] or ns.fontStyles.GLASS
        rawset(sampleTitle, "suiFixedFont", ns.TITLEFONT); rawset(sampleBody, "suiFixedFont", ns.FONT)
        ns:Font(sampleTitle, 16, true); ns:Font(sampleBody, 13)
        sampleTitle:SetText(ns:Tr(st.name))
        sampleBody:SetText(ns:Tr("This is how your interface reads now.") .. "  0123456789")
    end
    page.LetteringSample()
    Y = Y - 26
    Header(page, "Menu and bars", 0, Y - 68, { sub = true })
    local portraitButtons = {}                               -- (filled in the Portraits and class colors section, below)
    local frameStyleButtons = {}                             -- (the same section: Starcut or Classic)
    local modes = { "HIDE", "HOVER", "DIM", "SHOW" }
    local modeNames = { HIDE = "Hidden (Menu button)", HOVER = "Show on hover", DIM = "Dimmed", SHOW = "Shown" }
    local mbtn
    mbtn = ns:CreateButton(page, "", 300, 24, function()
        local cur = ns.db.microMode or "HIDE"
        local nextMode = modes[1]
        for i, m in ipairs(modes) do if m == cur then nextMode = modes[i % #modes + 1] end end
        ns.db.microMode = nextMode
        mbtn.text:SetText(ns:Tr("Game menu & bag bar: ") .. ns:Tr(modeNames[nextMode]))
        O.frame.note:Show()
    end)
    mbtn:SetPoint("TOPLEFT", 0, Y - 102)
    local barPanel = ns:CreateCheckbox(page, "Frame behind action bars", ns.db.barPanel, function(v)
        ns.db.barPanel = v
        if ns.ApplyBarPanels then ns:ApplyBarPanels() end
    end)
    barPanel:SetWidth(300)
    barPanel:SetPoint("TOPLEFT", 330, Y - 102)
    barPanel:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(ns:Tr("Frame behind action bars"))
        GameTooltip:AddLine(ns:Tr("Draws a themed panel behind each action bar. Off, the buttons stand on their own."), 1, 1, 1, true)
        GameTooltip:Show()
    end)
    barPanel:HookScript("OnLeave", function() GameTooltip:Hide() end)
    page.barPanel = barPanel
    mbtn.text:SetText(ns:Tr("Game menu & bag bar: ") .. ns:Tr(modeNames[ns.db.microMode or "HIDE"] or modeNames.HIDE))

    -- your own theme: three colors, a name, save
    local EY = Y - 142
    Header(page, "Make your own theme", 0, EY, { sub = true })
    local msg = page:CreateFontString(nil, "OVERLAY")
    ns:Font(msg, 11)
    msg:SetPoint("TOPLEFT", 200, EY - 2)
    msg:SetWidth(530)
    msg:SetJustifyH("LEFT")
    ns:Paint(msg, "SetTextColor", "faint")
    msg:SetText(ns:Tr("Pick colors and watch the interface change. Give it a name and save it to keep it."))

    -- The definition being edited: the current theme if it is one of yours, otherwise a new unsaved
    -- one started from the colors on screen right now.
    local function Work()
        local t = ns.themes[ns.db.theme]
        if t and t.custom then return ns.db.customThemes[t.customName], t.customName end
        local ar, ag, ab = ns:AccentColor(ns.db.accent or "AZURE")
        ns.themeOpened["*"] = nil                            -- (14.0: a new start, so "Reset" comes back to here)
        ns:SaveCustomTheme("*", { panel = { th.bg[1], th.bg[2], th.bg[3] }, rim = { th.border[1], th.border[2], th.border[3] }, accent = { ar, ag, ab },
                                  style = ns.style })       -- starts in the family you are looking at
        ns.db.theme, ns.db.accent = "U:*", "CUSTOM"
        return ns.db.customThemes["*"], "*"
    end
    -- (14.0) A locked theme of yours takes no changes: say so where the hints go.
    local function Locked()
        local t = ns.themes[ns.db.theme]
        if t and t.custom and ns:ThemeLocked(t.customName) then
            msg:SetText("|cffffd100" .. ns:Tr("This theme is locked. Unlock it to change it.") .. "|r")
            return true
        end
        return false
    end
    -- (14.0) Every change to the theme being made goes through here: fn(def) changes the definition, or
    -- returns a new one whose colors are taken. quiet: only words changed, nothing to repaint.
    local function Edit(fn, quiet)
        if Locked() then return false end
        local t = ns.themes[ns.db.theme]
        local _, name = Work()
        if not ns:ThemeChange(name, fn) then return false end
        if quiet and t and t.custom then Refresh() else Changed() end      -- (a built-in theme just became your unsaved one: that shows)
        return true
    end
    local function SetPart(part, r, g, b)
        return Edit(function(def)
            def[part] = { r, g, b }
            if part == "text" and type(r) ~= "number" then def.text = nil end      -- (14.0) no color: the lettering follows the panel again
            if part == "accent" then ns.db.accent = "CUSTOM" end
        end)
    end
    page.SetPart = SetPart                                   -- (also lets the editor be driven without the color wheel)

    -- glass or fantasy: the two families draw their panels differently (see-through panes with soft
    -- shadows, or solid panels with rims, grain and corner ornaments)
    local function SetStyle(style)
        return Edit(function(def) def.style = (style == "FANTASY" or style == "CELESTIAL") and style or "GLASS" end)
    end
    page.SetStyle = SetStyle
    local styleButtons = {}
    for i, def in ipairs({ { "GLASS", "Glass" }, { "FANTASY", "Fantasy" }, { "CELESTIAL", "Celestial" } }) do
        local b = Choice(def[2], 58, function() SetStyle(def[1]) end)
        b:SetPoint("TOPLEFT", 556 + (i - 1) * 60, EY - 28)
        b:HookScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(ns:Tr(def[2]))
            GameTooltip:AddLine(ns:Tr(def[1] == "GLASS" and "See-through panes with soft shadows and a bright top edge."
                or def[1] == "CELESTIAL" and "A night sky: a fine starfield, constellations and star points in the accent color."
                or "Solid panels with a dark rim, a grain and corner ornaments."), 1, 1, 1, true)
            GameTooltip:AddLine(ns:Tr("Your windows change family at once; the game's own windows and a few small parts finish after a /reload."), 0.6, 0.6, 0.6, true)
            GameTooltip:Show()
        end)
        b:HookScript("OnLeave", function() GameTooltip:Hide() end)
        styleButtons[def[1]] = b
    end

    local partButtons = {}
    -- (14.0, idea 229) and the lettering: a fourth button; a right-click on it gives the lettering back to the panel
    for i, def in ipairs({ { "panel", "Panel color" }, { "rim", "Rim color" }, { "accent", "Accent color" }, { "text", "Text color" } }) do
        local b = ns:CreateButton(page, def[2], 112, 24, function()
            if Locked() then return end
            local d = Work()
            local c = d[def[1]] or (ns.themes[ns.db.theme] and ns.themes[ns.db.theme].text) or { 0.93, 0.95, 0.98 }     -- (the text: as it shows now)
            if not PickColor(c[1], c[2], c[3], function(r, g, bl) SetPart(def[1], r, g, bl) end) then
                msg:SetText("|cffffd100" .. ns:Tr("This client has no color wheel to open.") .. "|r")
            end
            Refresh()
        end)
        b:SetPoint("TOPLEFT", (i - 1) * 136, EY - 28)
        if def[1] == "text" then
            b:HookScript("OnMouseUp", function(_, button)
                if button == "RightButton" then page.SetPart("text", nil) end
            end)
            O.Tip(b, "Text color", "The color of the words in your theme. Right-click: the words follow the panel again (dark on a light panel, light on a dark one).")
        end
        local chip = b:CreateTexture(nil, "OVERLAY")           -- shows the color itself
        chip:SetTexture(ns.FLAT)
        chip:SetSize(14, 14)
        chip:SetPoint("LEFT", b, "RIGHT", 6, 0)
        b.chip = chip
        partButtons[def[1]] = b
    end

    -- (14.0) Can it be read? One line that follows every change of color, and a button for the smallest
    -- change that makes it readable (the sums are ns:ThemeDefProblems, the same as the built-in themes' test).
    local warn = page:CreateFontString(nil, "OVERLAY")
    ns:Font(warn, 11)
    warn:SetPoint("TOPLEFT", 0, EY - 64)
    warn:SetWidth(620)
    warn:SetJustifyH("LEFT")
    if warn.SetWordWrap then warn:SetWordWrap(false) end
    ns:Paint(warn, "SetTextColor", "faint")
    local function Fix()
        if not Edit(function(def) return (ns:ThemeDefFix(def)) end) then return false end
        msg:SetText(ns:SignalHex("good") .. ns:Tr("The colors moved just far enough to be easy to read.") .. "|r")
        return true
    end
    page.Fix = Fix
    local fix = ns:CreateButton(page, "Fix it", 100, 22, Fix)
    fix:SetPoint("TOPLEFT", 636, EY - 59)
    fix:Hide()

    -- (14.0) lighter, darker, a palette from the accent or from your class color, and back to how it was
    local function Shade(way)
        return Edit(function(def) return ns:ThemeDefShade(def, way) end)
    end
    local function Match(accent)                             -- the panel and the rim from one color: the accent on screen, or the one given
        if not accent then
            local r, g, b = ns:AccentColor(ns.db.accent or "AZURE")
            accent = { r, g, b }
        end
        return Edit(function(def)
            ns.db.accent = "CUSTOM"
            return ns:ThemeDefFromAccent(accent, def.style, ns.ThemeDefPale(def))
        end)
    end
    local function FromClass()
        local accent = ns:ClassAccent()
        if not accent then
            msg:SetText("|cffffd100" .. ns:Tr("The game has not said your class color yet.") .. "|r")
            return false
        end
        return Match(accent)
    end
    local function Reset()
        if Locked() then return false end
        local t = ns.themes[ns.db.theme]
        if t and t.custom and ns:ThemeReset(t.customName) then
            msg:SetText(ns:SignalHex("good") .. ns:Tr("Back to how it was when you opened it.") .. "|r")
            Changed()
            return true
        end
        msg:SetText(ns:Tr("Nothing has changed since you opened it."))
        return false
    end
    page.Shade, page.Match, page.FromClass, page.Reset = Shade, Match, FromClass, Reset
    local tools = {}
    local function Tool(label, w, fn, tip)
        local b = ns:CreateButton(page, label, w, 24, fn)
        tools[#tools + 1] = b
        b:HookScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(ns:Tr(label))
            GameTooltip:AddLine(ns:Tr(tip), 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:HookScript("OnLeave", function() GameTooltip:Hide() end)
        return b
    end
    Tool("Make lighter", 112, function() Shade(1) end, "The panel and the rim a step lighter. A readable theme stays readable: a dark one, made lighter often enough, turns into a light one.")
    Tool("Make darker", 112, function() Shade(-1) end, "The panel and the rim a step darker. A readable theme stays readable.")
    Tool("Match these to my accent", 196, function() Match() end, "Makes a panel and a rim that go with your accent color: a whole palette from one color.")
    Tool("From my class color", 164, function() FromClass() end, "Your class color as the accent, with a panel and a rim to match.")
    local reset = Tool("Reset", 86, function() Reset() end, "Back to how this theme was when you opened it this session.")
    -- (14.0) the five side by side, each as wide as its label needs (at least as wide as in English), and all of
    -- them narrowed together if that would run past the page's 736 pixels (German and Russian labels are longer)
    do
        local wants = {}
        for i, b in ipairs(tools) do wants[i] = math.max(b.suiW or 80, O.LabelWidth(b) + 16) end
        local widths = O.RowWidths(wants, 736, 6, 40)
        local x = 0
        for i, b in ipairs(tools) do
            b:SetWidth(widths[i])
            b:SetPoint("TOPLEFT", x, EY - 88)
            x = x + widths[i] + 6
        end
        page.toolRowWidth = x - 6
    end

    local nameBox = ns:CreateEditBox(page, 330, 24, "Name for your theme, or a theme string to import")
    nameBox:SetPoint("TOPLEFT", 0, EY - 120)
    local SaveWords                                          -- (the words typed below are taken with a save)
    local function Save()
        local name = nameBox:GetText()
        name = type(name) == "string" and strtrim(name) or ""
        if name:sub(1, 6) == "SUIT1!" then name = "" end     -- (15.0: the box still holds a share code: saved under its own name)
        name = name:sub(1, 24)
        local now = ns.themes[ns.db.theme]
        if name == "" and now and now.custom and now.customName ~= "*" then name = now.customName end    -- (14.0) no new name: saved under its own
        if name == "" or name == "*" or name:find("[|:]") then
            msg:SetText(ns:SignalHex("bad") .. ns:Tr("Type a name for the theme first (letters and numbers).") .. "|r")
            return false
        end
        if ns:ThemeLocked(name) then                         -- (14.0)
            msg:SetText("|cffffd100" .. format(ns:Tr("%s is locked. Unlock it, or save under another name."), name) .. "|r")
            return false
        end
        if SaveWords then SaveWords() end
        local def, was = Work()
        local old = ns.db.customThemes[name]
        ns.db.theme = ns:SaveCustomTheme(name, { panel = def.panel, rim = def.rim, accent = def.accent, style = def.style,
            desc = def.desc, author = def.author, tags = def.tags, text = def.text,       -- (15.0: the lettering you chose goes along too)
            rev = old and ((old.rev or 1) + 1) or 1 })       -- (14.0: its words go along, and saving over a theme counts its version up)
        ns.db.accent = "CUSTOM"
        if was == "*" then ns:DeleteCustomTheme("*"); ns.themeOpened["*"] = nil end
        -- (15.0, idea 119) its share code at once, in the box and selected, as Export puts it there
        local code = ns.ExportTheme and ns:ExportTheme() or ""
        page.savedCode = code
        nameBox:SetText(code)
        if code ~= "" and nameBox.HighlightText then nameBox:SetFocus(); nameBox:HighlightText() end
        msg:SetText(ns:SignalHex("good") .. format(ns:Tr("Saved as %s. Its code is in the box: press Ctrl+C to copy it and share it."), name) .. "|r")
        Changed()
        return true
    end
    page.SaveAs = function(name) nameBox:SetText(name); return Save() end
    local save = ns:CreateButton(page, "Save", 80, 24, Save)
    save:SetPoint("LEFT", nameBox, "RIGHT", 10, 0)
    local DeleteTheme = ns:ConfirmClick(function()
        local t = ns.themes[ns.db.theme]
        if not (t and t.custom) or Locked() then return end
        ns:DeleteCustomTheme(t.customName)
        ns.themeOpened[t.customName] = nil
        ns.db.theme, ns.db.accent = "SMOKE", "AZURE"
        msg:SetText(ns:Tr("Theme deleted."))
        Changed()
    end)
    local delete = ns:CreateButton(page, "Delete", 80, 24, function(self, ...)
        local t = ns.themes[ns.db.theme]
        if not (t and t.custom) then                                 -- (asked before anything is armed)
            msg:SetText("|cffffd100" .. ns:Tr("Only themes you made can be deleted.") .. "|r")
            return
        end
        if Locked() then return end
        return DeleteTheme(self, ...)
    end)
    delete:SetPoint("LEFT", save, "RIGHT", 10, 0)
    page.Delete = function() delete:Click() end

    -- share a theme as text: Export puts the string in the name box to copy; Import reads one pasted there
    local export = ns:CreateButton(page, "Export", 80, 24, function()
        nameBox:SetText(ns:ExportTheme())
        nameBox:SetFocus()
        nameBox:HighlightText()
        msg:SetText(ns:SignalHex("good") .. ns:Tr("The theme is in the box as text. Press Ctrl+C to copy it.") .. "|r")
    end)
    export:SetPoint("LEFT", delete, "RIGHT", 10, 0)
    local import = ns:CreateButton(page, "Import", 80, 24, function()
        local ok, result = ns:ImportTheme(nameBox:GetText())
        if ok then
            nameBox:SetText("")
            msg:SetText(ns:SignalHex("good") .. format(ns:Tr("Imported as %s."), result) .. "|r")
            Changed()
        else
            msg:SetText(ns:SignalHex("bad") .. ns:Tr(result) .. "  " .. ns:Tr("Paste a theme string into the box first.") .. "|r")
        end
    end)
    import:SetPoint("LEFT", export, "RIGHT", 6, 0)
    if nameBox.SetMaxLetters then nameBox:SetMaxLetters(0) end

    -- (14.0) A few words about the theme, who made it, and tags: kept in the theme and in its share code.
    local function NowDef()
        local t = ns.themes[ns.db.theme]
        if t and t.custom then return ns.db.customThemes[t.customName], t.customName end
    end
    local function SetWords(field, text)
        if type(text) ~= "string" or not (field == "desc" or field == "author" or field == "tags") then return false end
        local cur = NowDef()
        local new
        if field == "tags" then
            new = ns.ThemeTagsFromText(text)
            if ns.ThemeTagsText({ tags = new }) == ns.ThemeTagsText(cur) then return false end
        else
            new = ns.CleanThemeWords(text, field == "desc" and 80 or 24)
            if new == (cur and cur[field]) then return false end
        end
        return Edit(function(def) def[field] = new end, true)
    end
    page.SetWords = SetWords
    local wordBoxes = {}
    for _, def in ipairs({ { "desc", 330, 0, "A few words about it" }, { "author", 150, 340, "Made by" }, { "tags", 236, 500, "Tags, with commas between" } }) do
        local box = ns:CreateEditBox(page, def[2], 24, def[4])
        box:SetPoint("TOPLEFT", def[3], EY - 152)
        if box.SetMaxLetters then box:SetMaxLetters(def[1] == "author" and 24 or 80) end
        box:HookScript("OnEditFocusLost", function(self) SetWords(def[1], self:GetText()) end)
        wordBoxes[def[1]] = box
    end
    SaveWords = function()
        for field, box in pairs(wordBoxes) do
            if rawget(box, "suiTyped") then SetWords(field, box:GetText()) end
        end
    end
    for _, box in pairs(wordBoxes) do
        box:HookScript("OnTextChanged", function(self, user) if user then self.suiTyped = true end end)
    end
    -- (14.0) a copy of the theme in use to change as you like (a built-in one too), and a lock
    local function Duplicate()
        local t = ns.themes[ns.db.theme or "SMOKE"]
        if t and t.custom and t.customName == "*" then
            msg:SetText("|cffffd100" .. ns:Tr("Give it a name and save it first.") .. "|r")
            return false
        end
        local key, name = ns:DuplicateTheme(ns.db.theme or "SMOKE")
        if not key then return false end
        if ns:UseTheme(key, "CUSTOM") == false then O.frame.note:Show() end
        msg:SetText(ns:SignalHex("good") .. format(ns:Tr("Copied as %s. Change it as you like."), name) .. "|r")
        Refresh()
        return key
    end
    page.Duplicate = Duplicate
    local duplicate = ns:CreateButton(page, "Duplicate this theme", 170, 24, function() Duplicate() end)
    duplicate:SetPoint("TOPLEFT", 0, EY - 184)
    local function ToggleLock()
        local def, name = NowDef()
        if not def or name == "*" then
            msg:SetText("|cffffd100" .. ns:Tr("Only a theme you saved can be locked.") .. "|r")
            return false
        end
        ns:SetThemeLocked(name, not def.locked)
        msg:SetText(ns:Tr(ns:ThemeLocked(name) and "Locked: nothing changes it until you unlock it." or "Unlocked."))
        Refresh()
        return true
    end
    page.ToggleLock = ToggleLock
    local lock = ns:CreateButton(page, "Lock", 110, 24, function() ToggleLock() end)
    lock:SetPoint("LEFT", duplicate, "RIGHT", 6, 0)
    local credit = page:CreateFontString(nil, "OVERLAY")
    ns:Font(credit, 11)
    credit:SetPoint("LEFT", lock, "RIGHT", 12, 0)
    credit:SetWidth(430)
    credit:SetJustifyH("LEFT")
    if credit.SetWordWrap then credit:SetWordWrap(false) end
    ns:Paint(credit, "SetTextColor", "faint")
    -- what the theme says of itself, in one line: "By Dusty  ·  version 3  ·  dark, warm  ·  locked"
    function page.Credit(def)
        local parts = {}
        if type(def) ~= "table" then return "" end
        if def.author then parts[#parts + 1] = format(ns:Tr("By %s"), def.author) end
        if def.rev and def.rev > 1 then parts[#parts + 1] = format(ns:Tr("version %d"), def.rev) end
        if def.tags then parts[#parts + 1] = ns.ThemeTagsText(def) end
        if def.locked then parts[#parts + 1] = ns:Tr("locked") end
        return table.concat(parts, "  ·  ")
    end
    -- the line that says whether it can be read; returns the text and whether something is wrong
    function page.Readable(def)
        if type(def) ~= "table" then return "", false end
        local problems = ns:ThemeDefProblems(def)
        local t = ns.ThemeFromDef("?", ns:CleanThemeDef(def))
        if #problems == 0 then
            return format(ns:Tr("Easy to read: words %s:1, rim %s:1."), format("%.1f", ns.ThemeContrast(t.text, t.bg)), format("%.1f", ns.ThemeContrast(t.border, t.bg))), false
        end
        local WHAT = { text = "the words (%s:1, needs %s:1)", dim = "the quieter words (%s:1, needs %s:1)", border = "the rim (%s:1, needs %s:1)" }
        local parts = {}
        for _, p in ipairs(problems) do parts[#parts + 1] = format(ns:Tr(WHAT[p.kind]), format("%.1f", p.ratio), tostring(p.need)) end
        return format(ns:Tr("Hard to see on this panel: %s."), table.concat(parts, ", ")), true
    end

    -- (14.0) The picker, from outside: "new" on the tiles of themes that came with this version, and its
    -- search also finds your own themes by description, author and tag (and "new" finds the new ones).
    local draw0, matches0 = picker.Draw, picker.Matches
    function picker.Draw()
        draw0()
        local count = 0
        for i, key in ipairs(picker.list) do
            local b = picker.tiles[i]
            local on = b and ns:IsNewTheme(key) or false
            local badge = b and rawget(b, "newBadge")
            if on and not badge then
                badge = CreateFrame("Frame", nil, b)
                badge:SetSize(30, 13)
                badge:SetPoint("TOPLEFT", b.swatch, "TOPLEFT", -3, 3)
                if badge.SetFrameLevel and b.swatch.GetFrameLevel then badge:SetFrameLevel((tonumber(b.swatch:GetFrameLevel()) or 1) + 2) end
                badge.plate = badge:CreateTexture(nil, "BACKGROUND")
                badge.plate:SetTexture(ns.FLAT)
                badge.plate:SetAllPoints()
                badge.plate:SetVertexColor(0, 0, 0, 0.78)
                badge.text = badge:CreateFontString(nil, "OVERLAY")
                ns:Font(badge.text, 9)
                badge.text:SetPoint("CENTER", 0, 0)
                badge.text:SetTextColor(1, 0.82, 0.25)
                b.newBadge = badge
            end
            if badge then
                if on then
                    badge.text:SetText(ns:Tr("new"))
                    if badge.text.GetStringWidth then
                        local w = badge.text:GetStringWidth()
                        if type(w) == "number" and not ns:IsSecret(w) and w > 0 then badge:SetWidth(math.max(24, w + 8)) end
                    end
                end
                badge:SetShown(on)
            end
            if b then b.isNew = on end
            if on then count = count + 1 end
        end
        picker.newCount = count
    end
    function picker.Matches(text)
        local out = matches0(text)
        local words = {}
        for w in tostring(text or ""):lower():gmatch("%S+") do words[#words + 1] = w end
        if #words == 0 then return out end
        local have = {}
        for _, key in ipairs(out) do have[key] = true end
        local newWord = #words == 1 and (words[1] == "new" or words[1] == ns:Tr("new"):lower())
        for _, key in ipairs(ns.themeOrder) do
            local t = ns.themes[key]
            local d = t and type(t.custom) == "table" and t.custom or nil
            local hit = newWord and ns:IsNewTheme(key)
            if d and not hit then
                local hay = (tostring(t.name) .. "\n" .. (d.desc or "") .. "\n" .. (d.author or "") .. "\n" .. ns.ThemeTagsText(d)):lower()
                hit = true
                for _, w in ipairs(words) do if not hay:find(w, 1, true) then hit = false; break end end
            end
            if hit and not have[key] then out[#out + 1] = key; have[key] = true end
        end
        return out
    end

    Refresh = function()
        ns:RegisterCustomThemes()
        picker.Sync()
        for key, sw in pairs(swatches) do
            if key == (ns.db.accent or "AZURE") then sw:SetBackdropBorderColor(1, 1, 1, 1) else sw:SetBackdropBorderColor(0, 0, 0, 1) end
        end
        for key, b in pairs(fontButtons) do Mark(b, key == (ns.db.fontStyle or "GLASS")) end
        if page.LetteringSample then pcall(page.LetteringSample) end
        barPanel:SetChecked(ns.db.barPanel)
        for key, b in pairs(portraitButtons) do Mark(b, key == (ns.db.ufPortrait or "3D")) end
        for key, b in pairs(frameStyleButtons) do Mark(b, key == ((ns.db.ufStyle == "CLASSIC") and "CLASSIC" or "STARCUT")) end
        -- the three chips show the colors that an edit would start from
        local t = ns.themes[ns.db.theme]
        local def = (t and t.custom) and ns.db.customThemes[t.customName] or nil
        local ar, ag, ab = ns:AccentColor(ns.db.accent or "AZURE")
        local now = { panel = def and def.panel or { th.bg[1], th.bg[2], th.bg[3] }, rim = def and def.rim or { th.border[1], th.border[2], th.border[3] },
                      accent = { ar, ag, ab }, text = { ns:Role("text") } }      -- (14.0: the words as they show)
        for part, b in pairs(partButtons) do b.chip:SetVertexColor(now[part][1], now[part][2], now[part][3], 1) end
        local family = def and def.style or ns.style
        for key, b in pairs(styleButtons) do Mark(b, key == family) end
        -- (14.0) can it be read, its words, its lock
        local line, bad = page.Readable(def)
        page.readableText, page.readableBad = line, bad
        warn:SetText(bad and ("|cffffd100" .. line .. "|r") or line)
        fix:SetShown(bad)
        for field, box in pairs(wordBoxes) do
            if not (box.HasFocus and box:HasFocus()) then
                box.suiTyped = nil
                box:SetText(field == "tags" and ns.ThemeTagsText(def) or (def and def[field]) or "")
            end
        end
        local name = t and t.custom and t.customName
        lock.text:SetText(ns:Tr((name and ns:ThemeLocked(name)) and "Unlock" or "Lock"))
        reset:SetAlpha((name and ns:ThemeChanged(name)) and 1 or 0.55)       -- (dimmed while there is nothing to go back to)
        credit:SetText(page.Credit(def))
    end
    -- Portraits and class colors: what the portraits show, and each class's own color (this used to be
    -- the Class Colors tab, and the portrait choice was a section of its own).
    -- Theme by place: a theme for cities, dungeons, raids and everywhere else (see Journey.lua)
    local TY = EY - 184 - 24 - 16                            -- (14.0: under the maker's six rows)
    Header(page, "Theme by place", 0, TY, { sub = true })
    local tbp = ns:CreateCheckbox(page, "Switch by itself as I travel", ns.db.themeByPlace, function(v)
        ns.db.themeByPlace = v
        if v then ns.db.themeHome = ns.db.themeHome or ns.db.theme; ns:ApplyPlaceTheme() end
        Refresh()
    end)
    tbp:SetWidth(300)
    tbp:SetPoint("TOPLEFT", 200, TY + 2)
    local placeRows = {}
    for i, def in ipairs(ns.PLACES or {}) do
        local y = TY - 30 - (i - 1) * 28
        local label = page:CreateFontString(nil, "OVERLAY")
        ns:Font(label, 12)
        ns:Paint(label, "SetTextColor", "dim")
        label:SetPoint("TOPLEFT", 0, y - 5)
        label:SetText(ns:Tr(def[2]))
        local now = page:CreateFontString(nil, "OVERLAY")
        ns:Font(now, 12)
        now:SetPoint("TOPLEFT", 150, y - 5)
        now:SetWidth(240)
        now:SetJustifyH("LEFT")
        local use = ns:CreateButton(page, "Use my current theme", 170, 22, function()
            ns.db.placeThemes[def[1]] = ns.db.theme
            Refresh()
        end)
        use:SetPoint("TOPLEFT", 400, y)
        local clear = ns:CreateButton(page, "Clear", 70, 22, function()
            ns.db.placeThemes[def[1]] = nil
            if ns.db.themeByPlace and ns.ApplyPlaceTheme then ns:ApplyPlaceTheme() end      -- (standing there now: back at once)
            Refresh()
        end)
        clear:SetPoint("LEFT", use, "RIGHT", 6, 0)
        placeRows[def[1]] = now
    end
    page.placeRows = placeRows
    local lookRefresh0 = Refresh
    Refresh = function()
        lookRefresh0()
        tbp:SetChecked(ns.db.themeByPlace)
        for key, fs in pairs(placeRows) do
            local t = ns.db.placeThemes[key] and ns.themes[ns.db.placeThemes[key]]
            if t then fs:SetText(ns:ThemeName(ns.db.placeThemes[key], "plain")); ns:Paint(fs, "SetTextColor", "text")
            else fs:SetText(ns:Tr(key == "world" and "the theme you choose above" or "no change")); ns:Paint(fs, "SetTextColor", "faint") end
        end
    end
    -- (14.0) Theme rules: "when <this> wear <that theme>", under the places (ThemeRulesPage.lua)
    local RY = TY - 30 - 4 * 28 - 16
    local rulesHeight, rulesRefresh = O.ThemeRulesBlock(page, RY)
    local lookRefresh1 = Refresh
    Refresh = function() lookRefresh1(); rulesRefresh() end
    local PY = RY - rulesHeight
    Header(page, "Frame style", 0, PY)                      -- (shown with the unit frames, in Frames and bars)
    -- the unit frames' style: Starcut (bars cut to points, a diamond portrait) or Classic (the box)
    local slabel = page:CreateFontString(nil, "OVERLAY")
    ns:Font(slabel, 12)
    ns:Paint(slabel, "SetTextColor", "dim")
    slabel:SetPoint("TOPLEFT", 0, PY - 36)
    slabel:SetText(ns:Tr("Frame style"))
    for i, def in ipairs({ { "STARCUT", "Starcut" }, { "CLASSIC", "Classic" } }) do
        local b = Choice(def[2], 150, function()
            ns.db.ufStyle = def[1]
            if InCombatLockdown() then ns:Print("The frame style will change when the fight is over.") end
            ns:ApplyFrameStyle()
            Refresh()
        end)
        b:SetPoint("TOPLEFT", 90 + (i - 1) * 156, PY - 30)
        frameStyleButtons[def[1]] = b
    end
    page.frameStyleButtons = frameStyleButtons
    PY = PY - 36                                              -- (the rows below move down one)
    local plabel = page:CreateFontString(nil, "OVERLAY")
    ns:Font(plabel, 12)
    ns:Paint(plabel, "SetTextColor", "dim")
    plabel:SetPoint("TOPLEFT", 0, PY - 36)
    plabel:SetText(ns:Tr("Portrait"))
    for i, def in ipairs({ { "3D", "3D model" }, { "2D", "2D picture" }, { "CLASS", "Class emblem" }, { "OFF", "None" } }) do
        local b = Choice(def[2], 150, function()
            ns.db.ufPortrait = def[1]
            if ns.RefreshUnitFrames then ns:RefreshUnitFrames() end
            Refresh()
        end)
        b:SetPoint("TOPLEFT", 90 + (i - 1) * 156, PY - 30)
        portraitButtons[def[1]] = b
    end
    local CC_H = 36 + #ns.classOrder * 24 + 8
    Header(page, "Class colors", 0, PY - 70)
    local cc = CreateFrame("Frame", nil, page)
    cc:SetPoint("TOPLEFT", 0, PY - 70 - 26)
    cc:SetSize(736, CC_H)
    BuildColors(cc)
    page.classColors = cc
    -- Contrast and text size (12.0; since 12.1 shown in Accessibility › Seeing, with the rest there).
    local AY = PY - 70 - 26 - CC_H - 24
    Header(page, "Contrast and text size", 0, AY)
    local access = {}
    local hlabel = page:CreateFontString(nil, "OVERLAY")
    ns:Font(hlabel, 12)
    ns:Paint(hlabel, "SetTextColor", "dim")
    hlabel:SetPoint("TOPLEFT", 0, AY - 36)
    hlabel:SetText(ns:Tr("High contrast"))
    for i, key in ipairs({ "CONTRAST", "FCONTRAST" }) do
        local b = Choice(ns:ThemeName(key), 200, function()
            local t = ns.themes[key]
            if not t then return end
            ns.db.theme = key
            ns.db.accent = t.accent or ns.db.accent
            if ns.NoteHomeTheme then ns:NoteHomeTheme() end
            Changed()
        end)
        b:SetPoint("TOPLEFT", 120 + (i - 1) * 206, AY - 30)
        access[key] = b
    end
    local tlabel = page:CreateFontString(nil, "OVERLAY")
    ns:Font(tlabel, 12)
    ns:Paint(tlabel, "SetTextColor", "dim")
    tlabel:SetPoint("TOPLEFT", 0, AY - 70)
    tlabel:SetText(ns:Tr("Text size"))
    for i, size in ipairs({ 100, 120, 140 }) do
        local b = Choice(size .. "%", 96, function()
            ns:SizeCommand("fontScale", tostring(size), 70, 200)
            Refresh()
        end)
        b:SetPoint("TOPLEFT", 120 + (i - 1) * 102, AY - 64)
        access["size" .. size] = b
    end
    local snote = page:CreateFontString(nil, "OVERLAY")
    ns:Font(snote, 10)
    ns:Paint(snote, "SetTextColor", "faint")
    snote:SetPoint("LEFT", access.size140, "RIGHT", 10, 0)
    snote:SetPoint("RIGHT", page, "TOPRIGHT", -8, AY - 76)   -- (15.7: level with the buttons' middle; wraps inside the card at any size or language)
    snote:SetJustifyH("LEFT")
    snote:SetText(ns:Tr("Any size from 70 to 200: /fgui textsize."))     -- (15.0 raised the most to 200)
    page.access = access

    local lookRefresh = Refresh
    page.Refresh = function()
        lookRefresh()
        if cc.Refresh then cc.Refresh() end
    end
    ns.lookPage = page                                       -- (lets the page be checked without the mouse)
    page.contentHeight = -(AY - 96) + 12                     -- down to the foot of Contrast and text size
    if page.area then page.area:SetContentHeight(page.contentHeight) end
    Refresh()
end


-- Page 4: class colors -------------------------------------------------------------------------------
function BuildColors(page)
    local th = ns.theme
    local rows, sliders, selected, syncing = {}, {}, nil, false
    local preview, emblem, title, customNote

    local intro = page:CreateFontString(nil, "OVERLAY")
    ns:Font(intro, 12)
    intro:SetPoint("TOPLEFT", 0, 0)
    intro:SetText(ns:Tr("Pick a class, then set its color. This changes Fantasy Glass UI's frames, emblems and class theme; the game's own windows keep theirs."))
    ns:Paint(intro, "SetTextColor", "dim")
    intro:SetWidth(730)
    intro:SetJustifyH("LEFT")

    local function ClassName(token)
        local n = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[token]
        if type(n) == "string" then return n end
        return token:sub(1, 1) .. token:sub(2):lower()
    end

    local function Paint()
        for token, row in pairs(rows) do
            local r, g, b = ns:ClassRGB(token)
            row.swatch:SetBackdropColor(r or 1, g or 1, b or 1, 1)
            row.name:SetTextColor(r or 1, g or 1, b or 1)
            row.custom:SetText(ns.db.classColors[token] and ns:Tr("custom") or "")
            if token == selected then ns:Paint(row.bg, "SetVertexColor", "@accent", 0.22) else row.bg:SetVertexColor(1, 1, 1, 0) end
        end
        if not selected then return end
        local r, g, b = ns:ClassRGB(selected)
        r, g, b = r or 1, g or 1, b or 1
        title:SetText(ClassName(selected))
        title:SetTextColor(r, g, b)
        preview:SetStatusBarColor(r, g, b)
        emblem:SetClass(selected, r, g, b)
        customNote:SetText(ns:Tr(ns.db.classColors[selected] and "Custom color" or "Game default"))
        syncing = true                                   -- move the sliders without treating it as an edit
        sliders[1].slider:SetValue(math.floor(r * 255 + 0.5))
        sliders[2].slider:SetValue(math.floor(g * 255 + 0.5))
        sliders[3].slider:SetValue(math.floor(b * 255 + 0.5))
        syncing = false
    end

    local function Changed()
        Paint()
        if ns.RefreshUnitFrames and not InCombatLockdown() then ns:RefreshUnitFrames() end
        O.frame.note:Show()
    end

    -- class list
    local i = 0
    for _, token in ipairs(ns.classOrder) do
        if ns:DefaultClassRGB(token) then                 -- only classes this client knows
            i = i + 1
            local row = CreateFrame("Button", nil, page)
            row:SetSize(250, 22)
            row:SetPoint("TOPLEFT", 0, -36 - (i - 1) * 24)
            row.bg = row:CreateTexture(nil, "BACKGROUND")
            row.bg:SetAllPoints()
            row.bg:SetTexture(ns.FLAT)
            row.bg:SetVertexColor(1, 1, 1, 0)
            row.swatch = CreateFrame("Frame", nil, row, ns.template)
            row.swatch:SetSize(26, 16)
            row.swatch:SetPoint("LEFT", 4, 0)
            row.swatch:SetBackdrop(ns.BACKDROP)
            row.swatch:SetBackdropBorderColor(0, 0, 0, 1)
            row.name = row:CreateFontString(nil, "OVERLAY")
            ns:Font(row.name, 13)
            row.name:SetPoint("LEFT", row.swatch, "RIGHT", 10, 0)
            row.name:SetText(ClassName(token))
            row.custom = row:CreateFontString(nil, "OVERLAY")
            ns:Font(row.custom, 10)
            row.custom:SetPoint("RIGHT", -6, 0)
            ns:Paint(row.custom, "SetTextColor", "faint")
            row:SetScript("OnClick", function() selected = token; Paint() end)
            rows[token] = row
            selected = selected or token
        end
    end

    -- editor
    local X = 290
    title = page:CreateFontString(nil, "OVERLAY")
    ns:Font(title, 20, true)
    title:SetPoint("TOPLEFT", X + 70, -44)
    customNote = page:CreateFontString(nil, "OVERLAY")
    ns:Font(customNote, 11)
    customNote:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    ns:Paint(customNote, "SetTextColor", "faint")

    local box = CreateFrame("Frame", nil, page)              -- the class's medallion, as the portraits show it
    box:SetSize(58, 58)
    box:SetPoint("TOPLEFT", X, -36)
    emblem = ns:CreateEmblem(box)
    page.emblem = emblem

    preview = ns:NewStatusBar(page, true)
    preview:SetSize(420, 26)
    preview:SetPoint("TOPLEFT", X, -104)
    preview:SetMinMaxValues(0, 1)
    preview:SetValue(0.8)
    local sample = ns:NewText(preview, 13, "LEFT")
    sample:SetPoint("LEFT", 8, 0)
    sample:SetText(ns:Tr("Health bar preview"))

    local function Component(index, label, y)
        local c = ns:CreateSlider(page, label, 0, 255, 1, 255, "%d", function(v)
            if syncing or not selected then return end
            local r, g, b = ns:ClassRGB(selected)
            local rgb = { r or 1, g or 1, b or 1 }
            rgb[index] = v / 255
            ns.db.classColors[selected] = rgb
            Changed()
        end)
        c:SetPoint("TOPLEFT", X, y)
        c:SetWidth(420)
        c.slider:SetWidth(420)
        sliders[index] = c
    end
    Component(1, "Red", -150)
    Component(2, "Green", -192)
    Component(3, "Blue", -234)

    -- the game's color wheel, for those who prefer it
    local wheel = ns:CreateButton(page, "Color wheel...", 130, 24, function()
        if not selected or type(ColorPickerFrame) ~= "table" then return end
        local token = selected
        local r, g, b = ns:ClassRGB(token)
        local before = ns.db.classColors[token]
        local function apply()
            local nr, ng, nb = ColorPickerFrame:GetColorRGB()
            if type(nr) == "number" then ns.db.classColors[token] = { nr, ng, nb }; Changed() end
        end
        local function cancel()
            ns.db.classColors[token] = before
            Changed()
        end
        if ColorPickerFrame.SetupColorPickerAndShow then
            ColorPickerFrame:SetupColorPickerAndShow({ r = r or 1, g = g or 1, b = b or 1, hasOpacity = false, swatchFunc = apply, cancelFunc = cancel })
        elseif ColorPickerFrame.SetColorRGB then
            ColorPickerFrame.func, ColorPickerFrame.cancelFunc, ColorPickerFrame.hasOpacity = apply, cancel, false
            ColorPickerFrame:SetColorRGB(r or 1, g or 1, b or 1)
            ColorPickerFrame:Show()
        end
    end)
    wheel:SetPoint("TOPLEFT", X, -286)
    local reset = ns:CreateButton(page, "Reset this class", 130, 24, function()
        if selected then ns.db.classColors[selected] = nil; Changed() end
    end)
    reset:SetPoint("LEFT", wheel, "RIGHT", 10, 0)
    local resetAll = ns:CreateButton(page, "Reset all", 130, 24, ns:ConfirmClick(function()
        ns.db.classColors = {}
        Changed()
    end))
    resetAll:SetPoint("LEFT", reset, "RIGHT", 10, 0)
    -- (14.0) as wide as their labels ("Diese Klasse zurücksetzen"), within the 736 pixels the page has
    local wants = {}
    for i, b in ipairs({ wheel, reset, resetAll }) do wants[i] = math.max(130, O.LabelWidth(b) + 16) end
    local widths = O.RowWidths(wants, 736 - X, 10, 60)
    wheel:SetWidth(widths[1]); reset:SetWidth(widths[2]); resetAll:SetWidth(widths[3])

    page.Refresh = Paint
    Paint()
end
O.BuildLook = BuildLook
